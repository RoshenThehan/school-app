export default async ({ req, res, log, error }) => {
  try {
    const backendUrl = process.env.NOVA_BACKEND_URL;
    const backendKey = process.env.NOVA_BACKEND_KEY;
    if (!backendUrl || !backendKey) {
      error("NOVA backend environment variables are missing.");
      return res.json({ success: false, message: "NOVA service is not configured yet." }, 503);
    }

    const body = req.bodyJson ?? {};
    const message = typeof body.message === "string" ? body.message.trim() : "";
    const history = Array.isArray(body.history) ? body.history : [];
    if (!message || message.length > 4000) {
      return res.json({ success: false, message: "Enter a message of up to 4,000 characters." }, 400);
    }

    const upstream = await fetch(new URL("/v1/chat", backendUrl), {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${backendKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ message, history: history.slice(-8) }),
      signal: AbortSignal.timeout(120000),
    });

    const payload = await upstream.json().catch(() => ({}));
    if (!upstream.ok || payload.success !== true || typeof payload.answer !== "string") {
      error(`NOVA backend returned HTTP ${upstream.status}`);
      return res.json({
        success: false,
        message: payload.detail || payload.message || "NOVA is temporarily unavailable.",
      }, upstream.status >= 400 && upstream.status < 500 ? upstream.status : 502);
    }

    return res.json({ success: true, answer: payload.answer });
  } catch (e) {
    error(String(e));
    return res.json({ success: false, message: "NOVA could not reach its AI engine. Please try again." }, 502);
  }
};
