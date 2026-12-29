import dotenv from "dotenv";

if (process.env.NODE_ENV !== "test") {
  dotenv.config();
}

export const env = {
  nodeEnv: process.env.NODE_ENV || "development",
  port: Number(process.env.PORT || 4000),
  frontendUrl: process.env.FRONTEND_URL || "",
  corsOrigins: (process.env.CORS_ORIGINS || "*")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean),

  // Supabase (when configured, persists to Supabase PostgreSQL; otherwise uses local store)
  supabaseUrl: process.env.SUPABASE_URL || "",
  supabaseAnonKey: process.env.SUPABASE_ANON_KEY || "",
  supabaseServiceRoleKey: process.env.SUPABASE_SERVICE_ROLE_KEY || "",

  // Security & Cryptography
  jwtSecret:
    process.env.JWT_SECRET ||
    "votex-dev-jwt-secret-change-in-production-64-chars-minimum-hex",
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || "12h",
  cnicHmacPepper:
    process.env.CNIC_HMAC_PEPPER ||
    "votex-dev-cnic-hmac-pepper-change-in-production",
  cnicAesKeyHex:
    process.env.CNIC_AES_KEY_HEX ||
    "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
  ballotHmacSecret:
    process.env.BALLOT_HMAC_SECRET ||
    "votex-dev-ballot-hmac-secret-change-in-production",

  // Ethereum Sepolia
  sepoliaRpcUrl:
    process.env.SEPOLIA_RPC_URL || "https://ethereum-sepolia-rpc.publicnode.com",
  sepoliaChainId: Number(process.env.SEPOLIA_CHAIN_ID || 11155111),
  legacyEvotingProxyAddress:
    process.env.LEGACY_EVOTING_PROXY_ADDRESS ||
    "0x4B767a2856F695Cb1e797879236cfa306B5eC4F0",
  legacyEvtTokenAddress:
    process.env.LEGACY_EVT_TOKEN_ADDRESS ||
    "0x80F11925940F0aEF883B03B17fD9A4220aBF4302",
  votexElectionProxyAddress:
    process.env.VOTEX_ELECTION_PROXY_ADDRESS ||
    "0x0000000000000000000000000000000000000000",
  votexEvtTokenAddress:
    process.env.VOTEX_EVT_TOKEN_ADDRESS ||
    "0x0000000000000000000000000000000000000000",

  // External Adapters — Official ID / NADRA
  nadraAdapterMode: process.env.NADRA_ADAPTER_MODE || "UNCONFIGURED",
  nadraApiUrl: process.env.NADRA_API_URL || "",
  nadraApiKey: process.env.NADRA_API_KEY || "",

  // External Adapters — Real SMS OTP (Twilio / Vonage)
  smsProvider: process.env.SMS_PROVIDER || "AUTO",
  twilioAccountSid: process.env.TWILIO_ACCOUNT_SID || "",
  twilioAuthToken: process.env.TWILIO_AUTH_TOKEN || "",
  twilioFromNumber: process.env.TWILIO_FROM_NUMBER || "",
  twilioVerifyServiceSid: process.env.TWILIO_VERIFY_SERVICE_SID || "",
  vonageApiKey: process.env.VONAGE_API_KEY || "",
  vonageApiSecret: process.env.VONAGE_API_SECRET || "",
  vonageFrom: process.env.VONAGE_FROM || "VOTEX",

  // External Adapters — Real Face Verification & Liveness (Face++ / Onfido / Sumsub / AWS Rekognition)
  faceProvider: process.env.FACE_PROVIDER || "UNCONFIGURED",
  faceppApiKey: process.env.FACEPP_API_KEY || "",
  faceppApiSecret: process.env.FACEPP_API_SECRET || "",
  faceppEndpoint: process.env.FACEPP_ENDPOINT || "https://api-us.faceplusplus.com",
  faceMatchThreshold: Number(process.env.FACE_MATCH_THRESHOLD || 80),
  faceLivenessThreshold: Number(process.env.FACE_LIVENESS_THRESHOLD || 80),
  onfidoApiToken: process.env.ONFIDO_API_TOKEN || "",
  sumsubAppToken: process.env.SUMSUB_APP_TOKEN || "",
  sumsubSecretKey: process.env.SUMSUB_SECRET_KEY || "",

  // KYC Security & Retention
  kycDocSigningSecret:
    process.env.KYC_DOC_SIGNING_SECRET ||
    "votex-dev-kyc-doc-signing-secret-change-in-production",
  kycSelfieRetentionHours: Number(process.env.KYC_SELFIE_RETENTION_HOURS || 24),
  kycDocRetentionDays: Number(process.env.KYC_DOC_RETENTION_DAYS || 90),

  firebaseProjectId: process.env.FIREBASE_PROJECT_ID || "",
  firebaseClientEmail: process.env.FIREBASE_CLIENT_EMAIL || "",
  firebasePrivateKey: process.env.FIREBASE_PRIVATE_KEY || "",

  // Email Engine: Resend API + Google Gmail (App Password / OAuth2) + Generic SMTP
  emailProvider: (process.env.EMAIL_PROVIDER || "AUTO").toUpperCase(),
  resendApiKey: process.env.RESEND_API_KEY || "",
  resendFromEmail: process.env.RESEND_FROM_EMAIL || process.env.SMTP_FROM || "VOTEX Civic <onboarding@resend.dev>",
  gmailUser: process.env.GMAIL_USER || "",
  gmailAppPassword: process.env.GMAIL_APP_PASSWORD || "",
  googleOauthUser: process.env.GOOGLE_OAUTH_USER || process.env.GMAIL_USER || "",
  googleOauthClientId: process.env.GOOGLE_OAUTH_CLIENT_ID || "",
  googleOauthClientSecret: process.env.GOOGLE_OAUTH_CLIENT_SECRET || "",
  googleOauthRefreshToken: process.env.GOOGLE_OAUTH_REFRESH_TOKEN || "",
  sendgridApiKey: process.env.SENDGRID_API_KEY || "",
  smtpHost: process.env.SMTP_HOST || "",
  smtpPort: Number(process.env.SMTP_PORT || 587),
  smtpUser: process.env.SMTP_USER || "",
  smtpPass: process.env.SMTP_PASS || "",
  smtpFrom: process.env.SMTP_FROM || "VOTEX Civic <noreply@votex.civic>",
};

export function isSupabaseConfigured(): boolean {
  return Boolean(env.supabaseUrl && env.supabaseServiceRoleKey);
}
