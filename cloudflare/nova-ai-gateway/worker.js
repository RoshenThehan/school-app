const SECURITY_HEADERS = {
  "Content-Type": "application/json; charset=utf-8",
  "Cache-Control": "no-store",
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "no-referrer",
  "Content-Security-Policy": "default-src 'none'; base-uri 'none'; frame-ancestors 'none'",
  "Permissions-Policy": "camera=(), microphone=(), geolocation=()",
};

function json(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...SECURITY_HEADERS, ...extraHeaders },
  });
}

async function constantTimeSecretMatch(candidate, expected) {
  if (typeof candidate !== "string" || typeof expected !== "string" || !expected) {
    return false;
  }
  const encoder = new TextEncoder();
  const [candidateHash, expectedHash] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(candidate)),
    crypto.subtle.digest("SHA-256", encoder.encode(expected)),
  ]);
  const left = new Uint8Array(candidateHash);
  const right = new Uint8Array(expectedHash);
  let difference = 0;
  for (let index = 0; index < left.length; index += 1) {
    difference |= left[index] ^ right[index];
  }
  return difference === 0;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === "/health") {
      if (request.method !== "GET") {
        return json({ error: "Method not allowed" }, 405, { Allow: "GET" });
      }
      return json({ status: "ok" });
    }

    if (url.pathname !== "/v1/chat") {
      return json({ error: "Not found" }, 404);
    }
    if (request.method !== "POST") {
      return json({ success: false, error: "Method not allowed" }, 405, {
        Allow: "POST",
      });
    }

    const suppliedKey = request.headers.get("X-NOVA-Key") || "";
    if (
      !env.NOVA_API_KEY ||
      !(await constantTimeSecretMatch(suppliedKey, env.NOVA_API_KEY))
    ) {
      return json({ success: false, error: "Unauthorized" }, 401);
    }

    const declaredLength = Number(request.headers.get("Content-Length") || 0);
    if (declaredLength > 24 * 1024) {
      return json({ success: false, error: "Request is too large" }, 413);
    }

    let body;
    try {
      const raw = await request.text();
      if (raw.length > 24 * 1024) {
        return json({ success: false, error: "Request is too large" }, 413);
      }
      body = JSON.parse(raw);
    } catch {
      return json({ success: false, error: "Invalid JSON" }, 400);
    }

    if (!body || typeof body !== "object" || Array.isArray(body)) {
      return json({ success: false, error: "Invalid request body" }, 400);
    }

    const actorId = typeof body.actorId === "string" ? body.actorId.trim() : "";
    if (!/^[A-Za-z0-9_-]{1,128}$/.test(actorId)) {
      return json({ success: false, error: "Authenticated actor is required" }, 400);
    }

    const message = typeof body.message === "string" ? body.message.trim() : "";
    if (!message || message.length > 4000) {
      return json(
        { success: false, error: "Message must contain 1 to 4,000 characters" },
        400,
      );
    }

    const limit = await env.NOVA_RATE_LIMITER.limit({ key: actorId });
    if (!limit.success) {
      return json(
        { success: false, error: "Too many requests. Please wait and try again." },
        429,
        { "Retry-After": "60" },
      );
    }

    const history = Array.isArray(body.history)
      ? body.history
          .filter(
            (item) =>
              item &&
              ["user", "assistant"].includes(item.role) &&
              typeof item.content === "string" &&
              item.content.length <= 4000,
          )
          .slice(-8)
          .map((item) => ({ role: item.role, content: item.content }))
      : [];

    const messages = [
      {
        role: "system",
        content:
          "You are NOVA, the helpful AI assistant inside Bandagiriya National School. Be accurate, clear, respectful, and concise. For school matters, do not invent official information, marks, schedules, or policies. Ask the user to check with school staff when information is not provided.",
      },
      ...history,
      { role: "user", content: message },
    ];

    try {
      const result = await env.AI.run("@cf/qwen/qwen3.8-27b", {
        messages,
        reasoning_effort: "low",
      });
      const answer =
        result?.choices?.[0]?.message?.content ??
        result?.response ??
        result?.result?.response ??
        "";
      if (!answer) {
        return json(
          { success: false, error: "The AI model returned an empty response" },
          502,
        );
      }
      return json({
        success: true,
        answer: String(answer).trim(),
        model: "@cf/qwen/qwen3.8-27b",
      });
    } catch {
      return json(
        { success: false, error: "AI inference is temporarily unavailable" },
        502,
      );
    }
  },
};
