const SENSITIVE_KEYS = [
  "cnic",
  "password",
  "passwordHash",
  "token",
  "authToken",
  "authorization",
  "privateKey",
  "secret",
  "candidateId",
  "selectedCandidateId",
  "ballotChoice",
  "shareHex",
  "otp",
];

function sanitize(value: unknown): unknown {
  if (value === null || value === undefined) return value;
  if (typeof value === "string") {
    // Redact Pakistani CNIC pattern XXXXX-XXXXXXX-X if accidentally passed in a log message
    return value.replace(/\b\d{5}-\d{7}-\d\b/g, "[REDACTED_CNIC]");
  }
  if (Array.isArray(value)) {
    return value.map(sanitize);
  }
  if (typeof value === "object") {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      if (SENSITIVE_KEYS.some((sk) => k.toLowerCase().includes(sk.toLowerCase()))) {
        out[k] = "[REDACTED]";
      } else {
        out[k] = sanitize(v);
      }
    }
    return out;
  }
  return value;
}

export const logger = {
  info(message: string, meta?: Record<string, unknown>) {
    if (process.env.NODE_ENV === "test") return;
    console.log(
      JSON.stringify({
        level: "INFO",
        ts: new Date().toISOString(),
        msg: sanitize(message),
        ...(meta ? { meta: sanitize(meta) } : {}),
      })
    );
  },
  warn(message: string, meta?: Record<string, unknown>) {
    if (process.env.NODE_ENV === "test") return;
    console.warn(
      JSON.stringify({
        level: "WARN",
        ts: new Date().toISOString(),
        msg: sanitize(message),
        ...(meta ? { meta: sanitize(meta) } : {}),
      })
    );
  },
  error(message: string, meta?: Record<string, unknown>) {
    console.error(
      JSON.stringify({
        level: "ERROR",
        ts: new Date().toISOString(),
        msg: sanitize(message),
        ...(meta ? { meta: sanitize(meta) } : {}),
      })
    );
  },
};
