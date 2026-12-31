# NOVA AI Gateway security notes

The deployed Worker source is maintained in `worker.js`.

## Runtime bindings

- `AI`: Cloudflare Workers AI binding.
- `NOVA_API_KEY`: secret text binding. Never commit its value.
- `NOVA_RATE_LIMITER`: rate-limit binding, namespace `20261231`, 20 requests per 60 seconds per authenticated Appwrite user ID.

The Appwrite `admin-role-check` function authenticates the Appwrite user and passes the verified user ID as `actorId`. The Worker does not accept browser CORS requests; it is called server-to-server by Appwrite.

Responses include no-store, MIME-sniffing, framing, referrer and restrictive content-security headers. Request bodies and message/history lengths are bounded. Error responses do not include runtime exception details.

The Cloudflare Rate Limiting binding is approximate and evaluated per Cloudflare location; it is not a globally strict quota.
