import request from "supertest";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import nodemailer from "nodemailer";
import { createApp } from "../app";
import { sendTransactionalEmail } from "../services/emailService";
import { renderEmailVerificationOtpEmail } from "../services/emailTemplates";
import { store } from "../store/dataStore";

const app = createApp();

describe("Resend API + Google Gmail Email Engine & Auth OTP Lifecycle Suite", () => {
  const originalEnv = { ...process.env };

  beforeEach(() => {
    store.resetForTests();
    process.env = { ...originalEnv, NODE_ENV: "test" };
    delete process.env.RESEND_API_KEY;
    delete process.env.GMAIL_USER;
    delete process.env.GMAIL_APP_PASSWORD;
    delete process.env.GOOGLE_OAUTH_CLIENT_ID;
    delete process.env.SMTP_HOST;
  });

  afterEach(() => {
    process.env = { ...originalEnv };
    vi.restoreAllMocks();
  });

  it("dispatches real HTML email via Resend REST API when RESEND_API_KEY is configured", async () => {
    process.env.RESEND_API_KEY = "re_test_valid_key";
    process.env.RESEND_FROM_EMAIL = "VOTEX <onboarding@resend.dev>";

    const fetchSpy = vi.spyOn(globalThis, "fetch").mockResolvedValueOnce(
      new Response(JSON.stringify({ id: "re_msg_12345" }), { status: 200 })
    );

    const email = renderEmailVerificationOtpEmail({
      recipientName: "Hamza",
      otpCode: "482910",
    });
    const res = await sendTransactionalEmail({
      to: "hamza@example.com",
      email,
      purpose: "email_verify",
    });

    expect(res.dispatched).toBe(true);
    expect(res.provider).toBe("RESEND_LIVE");
    expect(res.messageId).toBe("re_msg_12345");
    expect(fetchSpy).toHaveBeenCalledTimes(1);
    const [url, init] = fetchSpy.mock.calls[0];
    expect(String(url)).toBe("https://api.resend.com/emails");
    expect(String((init as RequestInit).body)).toContain("482910");
  });

  it("automatically fails over from Resend error to Google Gmail SMTP when both are configured", async () => {
    process.env.RESEND_API_KEY = "re_test_key";
    process.env.GMAIL_USER = "votex.sender@gmail.com";
    process.env.GMAIL_APP_PASSWORD = "abcd efgh ijkl mnop";

    vi.spyOn(globalThis, "fetch").mockResolvedValueOnce(
      new Response(JSON.stringify({ message: "Domain not verified" }), { status: 403 })
    );
    const sendMailMock = vi.fn().mockResolvedValueOnce({ messageId: "<gmail-ok@gmail.com>" });
    vi.spyOn(nodemailer, "createTransport").mockReturnValueOnce({
      sendMail: sendMailMock,
    } as unknown as nodemailer.Transporter);

    const res = await sendTransactionalEmail({
      to: "citizen@gmail.com",
      email: renderEmailVerificationOtpEmail({ recipientName: "Citizen", otpCode: "918273" }),
      purpose: "email_verify",
    });

    expect(res.dispatched).toBe(true);
    expect(res.provider).toBe("GMAIL_SMTP_LIVE");
    expect(res.messageId).toBe("<gmail-ok@gmail.com>");
    expect(sendMailMock).toHaveBeenCalledTimes(1);
  });

  it("refuses to fake email delivery in production when no Resend or Gmail credentials exist", async () => {
    process.env.NODE_ENV = "production";
    const res = await sendTransactionalEmail({
      to: "citizen@example.com",
      email: renderEmailVerificationOtpEmail({ recipientName: "Citizen", otpCode: "112233" }),
      purpose: "email_verify",
    });
    expect(res.dispatched).toBe(false);
    expect(res.provider).toBe("PROVIDER_UNCONFIGURED");
  });

  it("verifies full Auth Email OTP journey: register, resend cooldown, resend, invalid/expired/reused OTP, password reset & health probe", async () => {
    // 1. Health endpoints (/health and /api/v1/system/health)
    const rootHealth = await request(app).get("/health");
    expect(rootHealth.status).toBe(200);
    const sysHealth = await request(app).get("/api/v1/system/health");
    expect(sysHealth.status).toBe(200);
    expect(sysHealth.body.emailEngine).toBeDefined();

    // 2. Register new account
    const reg = await request(app).post("/api/v1/auth/register").send({
      fullName: "Bilal Ahmed",
      email: "bilal.emailtest@votex.civic",
      password: "Password@2026!",
      phone: "+923001112299",
      cnic: "35202-7778889-1",
      age: 28,
      constituency: "NA-01 Federal Capital",
      address: "Islamabad",
      walletAddress: "0x9999999999999999999999999999999999999123",
    });
    expect(reg.status).toBe(201);
    const token = reg.body.token as string;
    const otp1 = reg.body.verification.sandboxOtpPreview as string;
    expect(otp1).toMatch(/^\d{6}$/);

    // 3. Immediate resend blocked by 60s cooldown (429)
    const earlyResend = await request(app)
      .post("/api/v1/auth/resend-otp")
      .set("Authorization", `Bearer ${token}`);
    expect(earlyResend.status).toBe(429);
    expect(earlyResend.body.error).toBe("OTP_RESEND_COOLDOWN");

    // 4. Invalid OTP rejected (400 INVALID_OTP)
    const badOtp = await request(app)
      .post("/api/v1/auth/verify-otp")
      .set("Authorization", `Bearer ${token}`)
      .send({ code: "000000" });
    expect(badOtp.status).toBe(400);
    expect(badOtp.body.error).toBe("INVALID_OTP");

    // 5. Expired OTP rejected (400 OTP_EXPIRED)
    store.otpVerifications[0].expiresAt = new Date(Date.now() - 5000).toISOString();
    const expiredOtp = await request(app)
      .post("/api/v1/auth/verify-otp")
      .set("Authorization", `Bearer ${token}`)
      .send({ code: otp1 });
    expect(expiredOtp.status).toBe(400);
    expect(expiredOtp.body.error).toBe("OTP_EXPIRED");

    // 6. Resend after cooldown -> verify fresh OTP -> block reuse (OTP_ALREADY_USED)
    store.otpVerifications[0].createdAt = new Date(Date.now() - 65_000).toISOString();
    const resendOk = await request(app)
      .post("/api/v1/auth/resend-otp")
      .set("Authorization", `Bearer ${token}`);
    expect(resendOk.status).toBe(200);
    const otp2 = resendOk.body.sandboxOtpPreview as string;

    const verifyOk = await request(app)
      .post("/api/v1/auth/verify-otp")
      .set("Authorization", `Bearer ${token}`)
      .send({ code: otp2 });
    expect(verifyOk.status).toBe(200);
    expect(verifyOk.body.emailVerified).toBe(true);

    const replay = await request(app)
      .post("/api/v1/auth/verify-otp")
      .set("Authorization", `Bearer ${token}`)
      .send({ code: otp2 });
    expect(replay.status).toBe(400);
    expect(replay.body.error).toBe("OTP_ALREADY_USED");

    // 7. Password reset OTP -> login with new password
    const forgot = await request(app)
      .post("/api/v1/auth/forgot-password")
      .send({ email: "bilal.emailtest@votex.civic" });
    expect(forgot.status).toBe(200);
    const resetOtp = forgot.body.sandboxOtpPreview as string;

    const reset = await request(app).post("/api/v1/auth/reset-password").send({
      email: "bilal.emailtest@votex.civic",
      otpCode: resetOtp,
      newPassword: "NewStrongPassword@2026!",
    });
    expect(reset.status).toBe(200);

    const loginNew = await request(app).post("/api/v1/auth/login").send({
      email: "bilal.emailtest@votex.civic",
      password: "NewStrongPassword@2026!",
    });
    expect(loginNew.status).toBe(200);
  });
});
