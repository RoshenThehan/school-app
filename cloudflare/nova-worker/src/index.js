export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
          "Access-Control-Allow-Headers": "Content-Type, X-NOVA-Key",
          "Access-Control-Max-Age": "86400",
        },
      });
    }

    if (!env.NOVA_BACKEND_URL || !env.NOVA_API_KEY) {
      return Response.json(
        { success: false, error: "NOVA gateway is not configured." },
        { status: 503 }
      );
    }

    if (url.pathname !== "/health" && url.pathname !== "/v1/chat") {
      return Response.json({ success: false, error: "Not found." }, { status: 404 });
    }

    if (url.pathname === "/v1/chat") {
      if (request.method !== "POST") {
        return Response.json({ success: false, error: "Method not allowed." }, { status: 405 });
      }
      const supplied = request.headers.get("X-NOVA-Key") || "";
      if (!constantTimeEqual(supplied, env.NOVA_API_KEY)) {
        return Response.json({ success: false, error: "Unauthorized." }, { status: 401 });
      }
    } else if (request.method !== "GET") {
      return Response.json({ success: false, error: "Method not allowed." }, { status: 405 });
    }

    const backend = env.NOVA_BACKEND_URL.replace(/\/$/, "");
    const target = backend + url.pathname;
    const headers = new Headers();
    headers.set("Accept", "application/json");

    if (url.pathname === "/v1/chat") {
      headers.set("Content-Type", "application/json");
      headers.set("Authorization", `Bearer ${env.NOVA_API_KEY}`);
    }

    let body;
    if (request.method === "POST") {
      const raw = await request.text();
      if (raw.length > 20000) {
        return Response.json({ success: false, error: "Request too large." }, { status: 413 });
      }
      body = raw;
    }

    try {
      const upstream = await fetch(target, {
        method: request.method,
        headers,
        body,
        signal: AbortSignal.timeout(120000),
      });
      const responseHeaders = new Headers(upstream.headers);
      responseHeaders.set("Cache-Control", "no-store");
      responseHeaders.set("Access-Control-Allow-Origin", "*");
      return new Response(upstream.body, {
        status: upstream.status,
        headers: responseHeaders,
      });
    } catch {
      return Response.json(
        { success: false, error: "NOVA backend is unavailable." },
        { status: 502 }
      );
    }
  },
};

function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}
