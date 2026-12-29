export interface RenderedEmail {
  subject: string;
  html: string;
  text: string;
}

function escapeHtml(input: string): string {
  return input
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

function wrapVotexLayout(params: {
  preheader: string;
  badgeText: string;
  badgeColor: string;
  heading: string;
  greeting: string;
  bodyHtml: string;
  footerNote: string;
}): string {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>${escapeHtml(params.heading)}</title>
</head>
<body style="margin:0;padding:0;background-color:#080B16;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#F5F3FF;">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;">${escapeHtml(params.preheader)}</div>
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#080B16;padding:32px 14px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:560px;background-color:#0C1224;border:1px solid #252D49;border-radius:20px;overflow:hidden;">
          <tr>
            <td style="padding:28px 28px 18px 28px;background:linear-gradient(135deg,#1C2345 0%,#0C1224 100%);border-bottom:1px solid #252D49;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                <tr>
                  <td>
                    <span style="display:inline-block;font-size:20px;font-weight:800;letter-spacing:3px;color:#F5F3FF;">VOTEX</span>
                    <div style="font-size:11px;font-weight:600;letter-spacing:1.4px;color:#E8C47A;margin-top:3px;">THE FUTURE OF DIGITAL DEMOCRACY</div>
                  </td>
                  <td align="right" valign="middle">
                    <span style="display:inline-block;padding:6px 12px;border-radius:999px;font-size:11px;font-weight:700;letter-spacing:0.6px;color:${params.badgeColor};background-color:rgba(54,217,245,0.12);border:1px solid ${params.badgeColor};">
                      ${escapeHtml(params.badgeText)}
                    </span>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
          <tr>
            <td style="padding:28px;">
              <h1 style="margin:0 0 12px 0;font-size:22px;line-height:1.3;color:#F5F3FF;">${escapeHtml(params.heading)}</h1>
              <p style="margin:0 0 18px 0;font-size:14.5px;line-height:1.6;color:#A7B0C5;">${escapeHtml(params.greeting)}</p>
              ${params.bodyHtml}
            </td>
          </tr>
          <tr>
            <td style="padding:18px 28px 24px 28px;background-color:#080B16;border-top:1px solid #1C2345;">
              <p style="margin:0 0 6px 0;font-size:12px;line-height:1.5;color:#A7B0C5;">${escapeHtml(params.footerNote)}</p>
              <p style="margin:0;font-size:11px;color:#6E7891;">&copy; ${new Date().getFullYear()} VOTEX Digital Democracy Platform &bull; Automated Security Notice &bull; Never share your verification codes.</p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`;
}

export function renderEmailVerificationOtpEmail(params: {
  recipientName: string;
  otpCode: string;
  expiresMinutes?: number;
}): RenderedEmail {
  const mins = params.expiresMinutes ?? 10;
  const html = wrapVotexLayout({
    preheader: `Your VOTEX verification code is ${params.otpCode}. Valid for ${mins} minutes.`,
    badgeText: "EMAIL VERIFICATION",
    badgeColor: "#36D9F5",
    heading: "Verify Your VOTEX Email Address",
    greeting: `Hello ${params.recipientName || "Citizen"}, enter the 6-digit verification code below in the VOTEX app to verify your email address.`,
    bodyHtml: `
      <div style="margin:22px 0;padding:22px;text-align:center;background-color:#141D35;border:1px solid #36D9F5;border-radius:16px;">
        <div style="font-size:11px;font-weight:700;letter-spacing:1.6px;color:#A7B0C5;margin-bottom:8px;">ONE-TIME VERIFICATION CODE</div>
        <div style="font-size:34px;font-weight:800;letter-spacing:10px;color:#36D9F5;font-family:'Courier New',monospace;">${escapeHtml(params.otpCode)}</div>
        <div style="font-size:12px;color:#E8C47A;margin-top:10px;">Expires automatically in ${mins} minutes &bull; Single-use only</div>
      </div>
      <p style="margin:0;font-size:13px;line-height:1.6;color:#A7B0C5;">If you did not create a VOTEX account or request this verification code, you can safely ignore this email.</p>
    `,
    footerNote: "VOTEX staff will never ask you for your OTP code or password.",
  });

  return {
    subject: `${params.otpCode} is your VOTEX Verification Code`,
    html,
    text: `Hello ${params.recipientName || "Citizen"},\n\nYour VOTEX email verification code is: ${params.otpCode}\n\nThis code expires in ${mins} minutes and can only be used once. Never share it with anyone.`,
  };
}

export function renderPasswordResetOtpEmail(params: {
  recipientName: string;
  otpCode: string;
  expiresMinutes?: number;
}): RenderedEmail {
  const mins = params.expiresMinutes ?? 15;
  const html = wrapVotexLayout({
    preheader: `Password reset verification code: ${params.otpCode}`,
    badgeText: "PASSWORD RESET",
    badgeColor: "#E8C47A",
    heading: "Reset Your VOTEX Password",
    greeting: `Hello ${params.recipientName || "Citizen"}, we received a request to reset your VOTEX account password.`,
    bodyHtml: `
      <div style="margin:22px 0;padding:22px;text-align:center;background-color:#141D35;border:1px solid #E8C47A;border-radius:16px;">
        <div style="font-size:11px;font-weight:700;letter-spacing:1.6px;color:#A7B0C5;margin-bottom:8px;">PASSWORD RESET CODE</div>
        <div style="font-size:34px;font-weight:800;letter-spacing:10px;color:#E8C47A;font-family:'Courier New',monospace;">${escapeHtml(params.otpCode)}</div>
        <div style="font-size:12px;color:#A7B0C5;margin-top:10px;">Expires in ${mins} minutes &bull; Single-use security code</div>
      </div>
      <p style="margin:0;font-size:13px;line-height:1.6;color:#A7B0C5;">If you did not request a password reset, please secure your email account immediately — your VOTEX password has not been changed.</p>
    `,
    footerNote: "This is an automated security email from VOTEX.",
  });

  return {
    subject: `${params.otpCode} — VOTEX Password Reset Code`,
    html,
    text: `Hello ${params.recipientName || "Citizen"},\n\nUse this code to reset your VOTEX password: ${params.otpCode}\n\nValid for ${mins} minutes. If you did not request this, ignore this email.`,
  };
}

export function renderRegistrationWelcomeEmail(params: {
  recipientName: string;
  constituency: string;
}): RenderedEmail {
  const html = wrapVotexLayout({
    preheader: "Welcome to VOTEX — Your citizen registration has been received.",
    badgeText: "REGISTRATION RECEIVED",
    badgeColor: "#26D6A0",
    heading: "Welcome to VOTEX Digital Democracy",
    greeting: `Welcome ${params.recipientName}, your citizen voter account for ${params.constituency} has been created.`,
    bodyHtml: `
      <div style="margin:18px 0;padding:18px;background-color:#141D35;border:1px solid #252D49;border-radius:14px;">
        <div style="font-size:13px;font-weight:700;color:#F5F3FF;margin-bottom:8px;">Next Steps to Unlock Your Ballot</div>
        <ol style="margin:0;padding-left:18px;font-size:13px;line-height:1.7;color:#A7B0C5;">
          <li>Verify your email address using the 6-digit OTP sent to your inbox.</li>
          <li>Complete identity checks in the VOTEX Verification Center.</li>
          <li>Once approved by the Election Commission, cast your private ballot in active elections.</li>
        </ol>
      </div>
    `,
    footerNote: "Your identity verification records are strictly separated from your private ballot selections.",
  });

  return {
    subject: "Welcome to VOTEX — Citizen Registration Received",
    html,
    text: `Welcome ${params.recipientName},\n\nYour VOTEX citizen registration for ${params.constituency} has been received. Please verify your email address in the VOTEX app to continue.`,
  };
}

export function renderLoginSecurityAlertEmail(params: {
  recipientName: string;
  timestampIso: string;
  ipOrContext?: string;
}): RenderedEmail {
  const html = wrapVotexLayout({
    preheader: "New sign-in detected on your VOTEX account.",
    badgeText: "SECURITY ALERT",
    badgeColor: "#9B6BFF",
    heading: "New Sign-In to Your VOTEX Account",
    greeting: `Hello ${params.recipientName}, we detected a successful sign-in to your VOTEX account.`,
    bodyHtml: `
      <div style="margin:18px 0;padding:16px;background-color:#141D35;border:1px solid #252D49;border-radius:14px;font-size:13px;color:#A7B0C5;line-height:1.7;">
        <div><strong style="color:#F5F3FF;">Time (UTC):</strong> ${escapeHtml(params.timestampIso)}</div>
        <div><strong style="color:#F5F3FF;">Access Context:</strong> ${escapeHtml(params.ipOrContext || "VOTEX Client App")}</div>
      </div>
      <p style="margin:0;font-size:13px;color:#A7B0C5;">If this was you, no action is needed. If you do not recognize this sign-in, reset your password immediately.</p>
    `,
    footerNote: "Protected by VOTEX multi-layer security monitoring.",
  });

  return {
    subject: "VOTEX Security Alert — New Account Sign-In",
    html,
    text: `Hello ${params.recipientName},\n\nA new sign-in to your VOTEX account was recorded at ${params.timestampIso}. If this was not you, reset your password immediately.`,
  };
}

export function renderAccountNotificationEmail(params: {
  recipientName: string;
  title: string;
  message: string;
  badgeText?: string;
}): RenderedEmail {
  const html = wrapVotexLayout({
    preheader: params.message.slice(0, 90),
    badgeText: params.badgeText || "ACCOUNT NOTICE",
    badgeColor: "#26D6A0",
    heading: params.title,
    greeting: `Hello ${params.recipientName || "Citizen"},`,
    bodyHtml: `
      <div style="margin:16px 0;padding:18px;background-color:#141D35;border:1px solid #252D49;border-radius:14px;font-size:14px;line-height:1.65;color:#F5F3FF;">
        ${escapeHtml(params.message)}
      </div>
    `,
    footerNote: "Open the VOTEX app to review your account status and active elections.",
  });

  return {
    subject: `VOTEX — ${params.title}`,
    html,
    text: `Hello ${params.recipientName || "Citizen"},\n\n${params.title}\n\n${params.message}`,
  };
}
