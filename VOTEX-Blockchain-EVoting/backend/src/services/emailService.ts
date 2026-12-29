import crypto from "crypto";
import nodemailer from "nodemailer";
import { env } from "../config/env";
import { fetchWithRetry } from "../adapters/externalAdapters";
import { logger } from "../utils/logger";
import { RenderedEmail } from "./emailTemplates";

export type ActiveEmailProvider =
  | "RESEND_LIVE"
  | "GMAIL_OAUTH2_LIVE"
  | "GMAIL_SMTP_LIVE"
  | "SENDGRID_LIVE"
  | "SMTP_LIVE"
  | "EMAIL_SANDBOX"
  | "PROVIDER_UNCONFIGURED";

export interface EmailSendResult {
  dispatched: boolean;
  provider: ActiveEmailProvider;
  providerConfigured: boolean;
  messageId?: string;
  errorReason?: string;
}

function getRuntimeEnv(key: string, fallback: string): string {
  return process.env[key] ?? fallback;
}

export function getEmailEngineStatus() {
  const resendConfigured = Boolean(getRuntimeEnv("RESEND_API_KEY", env.resendApiKey));
  const gmailOauthConfigured = Boolean(
    getRuntimeEnv("GOOGLE_OAUTH_USER", env.googleOauthUser) &&
      getRuntimeEnv("GOOGLE_OAUTH_CLIENT_ID", env.googleOauthClientId) &&
      getRuntimeEnv("GOOGLE_OAUTH_CLIENT_SECRET", env.googleOauthClientSecret) &&
      getRuntimeEnv("GOOGLE_OAUTH_REFRESH_TOKEN", env.googleOauthRefreshToken)
  );
  const gmailAppPassConfigured = Boolean(
    getRuntimeEnv("GMAIL_USER", env.gmailUser) &&
      getRuntimeEnv("GMAIL_APP_PASSWORD", env.gmailAppPassword)
  );
  const sendgridConfigured = Boolean(getRuntimeEnv("SENDGRID_API_KEY", env.sendgridApiKey));
  const smtpConfigured = Boolean(
    getRuntimeEnv("SMTP_HOST", env.smtpHost) &&
      getRuntimeEnv("SMTP_USER", env.smtpUser) &&
      getRuntimeEnv("SMTP_PASS", env.smtpPass)
  );

  const anyConfigured =
    resendConfigured ||
    gmailOauthConfigured ||
    gmailAppPassConfigured ||
    sendgridConfigured ||
    smtpConfigured;

  const preferredOrder: string[] = [];
  if (resendConfigured) preferredOrder.push("RESEND_LIVE");
  if (gmailOauthConfigured) preferredOrder.push("GMAIL_OAUTH2_LIVE");
  if (gmailAppPassConfigured) preferredOrder.push("GMAIL_SMTP_LIVE");
  if (sendgridConfigured) preferredOrder.push("SENDGRID_LIVE");
  if (smtpConfigured) preferredOrder.push("SMTP_LIVE");

  return {
    configured: anyConfigured,
    mode: getRuntimeEnv("EMAIL_PROVIDER", env.emailProvider).toUpperCase(),
    activeProviders: preferredOrder,
    resendConfigured,
    gmailAppPasswordConfigured: gmailAppPassConfigured,
    gmailOauth2Configured: gmailOauthConfigured,
    smtpConfigured,
  };
}

async function sendViaResend(to: string, rendered: RenderedEmail): Promise<EmailSendResult> {
  const apiKey = getRuntimeEnv("RESEND_API_KEY", env.resendApiKey);
  const from = getRuntimeEnv("RESEND_FROM_EMAIL", env.resendFromEmail);
  try {
    const resp = await fetchWithRetry(
      "https://api.resend.com/emails",
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${apiKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          from,
          to: [to],
          subject: rendered.subject,
          html: rendered.html,
          text: rendered.text,
        }),
      },
      { retries: 1, timeoutMs: 7000 }
    );
    if (resp.ok) {
      const json = (await resp.json()) as { id?: string };
      return {
        dispatched: true,
        provider: "RESEND_LIVE",
        providerConfigured: true,
        messageId: json.id || `rs-${crypto.randomBytes(6).toString("hex")}`,
      };
    }
    const errText = await resp.text().catch(() => "");
    logger.warn("Resend API returned non-OK status", {
      status: resp.status,
      detail: errText.slice(0, 180),
    });
    return {
      dispatched: false,
      provider: "RESEND_LIVE",
      providerConfigured: true,
      errorReason: `Resend rejected email (HTTP ${resp.status}). Verify sending domain or recipient.`,
    };
  } catch (err) {
    logger.error("Resend email dispatch error", { error: String(err) });
    return {
      dispatched: false,
      provider: "RESEND_LIVE",
      providerConfigured: true,
      errorReason: "Resend API request failed or timed out.",
    };
  }
}

async function sendViaGmailOAuth2(to: string, rendered: RenderedEmail): Promise<EmailSendResult> {
  const user = getRuntimeEnv("GOOGLE_OAUTH_USER", env.googleOauthUser);
  const clientId = getRuntimeEnv("GOOGLE_OAUTH_CLIENT_ID", env.googleOauthClientId);
  const clientSecret = getRuntimeEnv("GOOGLE_OAUTH_CLIENT_SECRET", env.googleOauthClientSecret);
  const refreshToken = getRuntimeEnv("GOOGLE_OAUTH_REFRESH_TOKEN", env.googleOauthRefreshToken);
  try {
    const transporter = nodemailer.createTransport({
      service: "gmail",
      auth: {
        type: "OAuth2",
        user,
        clientId,
        clientSecret,
        refreshToken,
      },
    });
    const info = await transporter.sendMail({
      from: `VOTEX Civic <${user}>`,
      to,
      subject: rendered.subject,
      text: rendered.text,
      html: rendered.html,
    });
    return {
      dispatched: true,
      provider: "GMAIL_OAUTH2_LIVE",
      providerConfigured: true,
      messageId: info.messageId,
    };
  } catch (err) {
    logger.error("Gmail OAuth2 email dispatch error", { error: String(err) });
    return {
      dispatched: false,
      provider: "GMAIL_OAUTH2_LIVE",
      providerConfigured: true,
      errorReason: "Gmail OAuth2 delivery failed. Check Google OAuth refresh token & Gmail API scope.",
    };
  }
}

async function sendViaGmailSmtp(to: string, rendered: RenderedEmail): Promise<EmailSendResult> {
  const user = getRuntimeEnv("GMAIL_USER", env.gmailUser);
  const pass = getRuntimeEnv("GMAIL_APP_PASSWORD", env.gmailAppPassword).replace(/\s+/g, "");
  try {
    const transporter = nodemailer.createTransport({
      host: "smtp.gmail.com",
      port: 465,
      secure: true,
      auth: { user, pass },
    });
    const info = await transporter.sendMail({
      from: `VOTEX Civic <${user}>`,
      to,
      subject: rendered.subject,
      text: rendered.text,
      html: rendered.html,
    });
    return {
      dispatched: true,
      provider: "GMAIL_SMTP_LIVE",
      providerConfigured: true,
      messageId: info.messageId,
    };
  } catch (err) {
    logger.error("Gmail SMTP email dispatch error", { error: String(err) });
    return {
      dispatched: false,
      provider: "GMAIL_SMTP_LIVE",
      providerConfigured: true,
      errorReason: "Gmail SMTP delivery failed. Verify 2-Step Verification and 16-char Google App Password.",
    };
  }
}

async function sendViaGenericSmtp(to: string, rendered: RenderedEmail): Promise<EmailSendResult> {
  const host = getRuntimeEnv("SMTP_HOST", env.smtpHost);
  const port = Number(getRuntimeEnv("SMTP_PORT", String(env.smtpPort)));
  const user = getRuntimeEnv("SMTP_USER", env.smtpUser);
  const pass = getRuntimeEnv("SMTP_PASS", env.smtpPass);
  const from = getRuntimeEnv("SMTP_FROM", env.smtpFrom);
  try {
    const transporter = nodemailer.createTransport({
      host,
      port,
      secure: port === 465,
      auth: { user, pass },
    });
    const info = await transporter.sendMail({
      from,
      to,
      subject: rendered.subject,
      text: rendered.text,
      html: rendered.html,
    });
    return {
      dispatched: true,
      provider: "SMTP_LIVE",
      providerConfigured: true,
      messageId: info.messageId,
    };
  } catch (err) {
    logger.error("Generic SMTP email dispatch error", { error: String(err) });
    return {
      dispatched: false,
      provider: "SMTP_LIVE",
      providerConfigured: true,
      errorReason: "SMTP email dispatch failed.",
    };
  }
}

/**
 * Unified Production Email Dispatcher:
 * - Supports Resend API, Google Gmail OAuth2, Google Gmail App Password SMTP, and generic SMTP.
 * - Automatic failover across configured providers when EMAIL_PROVIDER=AUTO.
 * - NEVER logs OTP values or API keys.
 * - NEVER fabricates successful email delivery in production (NODE_ENV === "production").
 */
export async function sendTransactionalEmail(params: {
  to: string;
  email: RenderedEmail;
  purpose: string;
}): Promise<EmailSendResult> {
  const status = getEmailEngineStatus();
  const mode = status.mode;
  const attempts: Array<() => Promise<EmailSendResult>> = [];

  if (mode === "GMAIL" && status.gmailAppPasswordConfigured) {
    attempts.push(() => sendViaGmailSmtp(params.to, params.email));
    if (status.resendConfigured) attempts.push(() => sendViaResend(params.to, params.email));
  } else if (mode === "GMAIL_OAUTH2" && status.gmailOauth2Configured) {
    attempts.push(() => sendViaGmailOAuth2(params.to, params.email));
    if (status.resendConfigured) attempts.push(() => sendViaResend(params.to, params.email));
  } else if (mode === "RESEND" && status.resendConfigured) {
    attempts.push(() => sendViaResend(params.to, params.email));
    if (status.gmailAppPasswordConfigured) attempts.push(() => sendViaGmailSmtp(params.to, params.email));
  } else {
    // AUTO priority: Resend API -> Gmail OAuth2 -> Gmail App Password SMTP -> Generic SMTP
    if (status.resendConfigured) attempts.push(() => sendViaResend(params.to, params.email));
    if (status.gmailOauth2Configured) attempts.push(() => sendViaGmailOAuth2(params.to, params.email));
    if (status.gmailAppPasswordConfigured) attempts.push(() => sendViaGmailSmtp(params.to, params.email));
    if (status.smtpConfigured) attempts.push(() => sendViaGenericSmtp(params.to, params.email));
  }

  let lastFailure: EmailSendResult | null = null;
  for (const attempt of attempts) {
    const res = await attempt();
    if (res.dispatched) {
      logger.info("Transactional email dispatched successfully", {
        provider: res.provider,
        purpose: params.purpose,
        recipientDomain: params.to.split("@")[1] || "unknown",
      });
      return res;
    }
    lastFailure = res;
  }

  if (lastFailure) {
    return lastFailure;
  }

  // No email provider configured at all
  const nodeEnv = process.env.NODE_ENV || env.nodeEnv;
  if (nodeEnv === "production") {
    logger.error("Email send blocked in production: no email provider configured", {
      purpose: params.purpose,
    });
    return {
      dispatched: false,
      provider: "PROVIDER_UNCONFIGURED",
      providerConfigured: false,
      errorReason:
        "Email service is not configured in production. Set RESEND_API_KEY or GMAIL_USER + GMAIL_APP_PASSWORD in backend environment variables.",
    };
  }

  logger.info("Email handled in non-production sandbox mode (no Resend/Gmail credentials configured)", {
    purpose: params.purpose,
    recipientDomain: params.to.split("@")[1] || "unknown",
  });
  return {
    dispatched: true,
    provider: "EMAIL_SANDBOX",
    providerConfigured: false,
    messageId: `SBX-EMAIL-${crypto.randomBytes(5).toString("hex").toUpperCase()}`,
  };
}
