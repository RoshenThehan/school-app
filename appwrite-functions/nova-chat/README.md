# NOVA AI 4.0 connection

NOVA does **not** need a third Appwrite Function. The Flutter app now sends
`action: "nova.chat"` to the existing `admin-role-check` function.

That existing function checks the signed-in user's active administrator or
teacher role, then forwards the request to the separately hosted NOVA model API.
It reads two environment variables at runtime:

- `NOVA_BACKEND_URL`: base URL of the deployed NOVA model API.
- `NOVA_BACKEND_KEY`: secret bearer key matching the model API's `NOVA_API_KEY`.

Set these as secret variables on the existing Appwrite Function only after the
model API is deployed. Never commit their values to GitHub or include them in
the Android APK.

The existing function timeout has been increased to 120 seconds. Deploy the
updated source for `admin-role-check` from `functions/admin-role-check`.
Do not deploy a separate `nova-chat` Appwrite Function.

**Current limitation:** this first integration allows signed-in users with an
active administrator or teacher record. Student/parent access requires a
separate identity-verification design; do not weaken the role check to make
the chat publicly callable.
