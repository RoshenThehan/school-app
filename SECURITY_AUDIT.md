# Security audit and hardening

**Scope:** repository branch `release/one-app-four-portals`, its Appwrite project configuration, and the `nova-ai-gateway` Worker metadata reviewed on 2026-12-31.

This is a code and configuration review, not a penetration test or a guarantee that the deployed system is vulnerability-free.

## Changes in this branch

- Student API responses now use an explicit safe projection. `PinHash` is not returned by administrator student listings, teacher student listings, or student create/update responses.
- The administrator function rejects non-POST requests.
- Student result login rejects oversized or malformed JSON requests and accepts only the known scrypt parameters and expected salt/hash lengths.
- Android disables application backup and cleartext HTTP traffic.
- Git ignores local environment files, Android signing credentials, service-account files, and private key files.
- Added Gitleaks history scanning, CodeQL JavaScript/TypeScript analysis, Flutter analysis/tests, and an npm production dependency audit workflow.
- Added weekly Dependabot checks for Flutter packages, the Appwrite function's npm dependency, and GitHub Actions.

## Controls confirmed in the reviewed source/configuration

- Administrator, teacher, and parent requests are authenticated against Appwrite user JWTs and checked against server-side role records.
- Teacher actions are checked against active class/section/subject assignments; parent record access is checked against the authenticated user's linked children.
- Parent result queries filter to published marks and return an allow-listed projection.
- Student PINs are stored as salted scrypt hashes and compared with `timingSafeEqual`.
- The Cloudflare Worker checks the `X-NOVA-Key` secret, bounds request size and message length, applies a per-actor rate-limiter binding, and emits restrictive security headers.
- The Appwrite database currently contains seven tables. All seven report empty table-level permission arrays; the app's database access is therefore through the server-side function paths rather than a direct client grant. Table row security is disabled, so keep those table permissions empty and do not grant broad client access.
- The Appwrite `admin-role-check` function is enabled, live, and configured for authenticated users. The student result function is enabled and live with public execution, which is expected for the admission-number/PIN login flow.

## Items that still require external verification or operational action

1. **Secret values:** `NOVA_BACKEND_KEY` is stored as an Appwrite secret variable and `NOVA_API_KEY` exists as a Cloudflare secret binding. Secret values are write-only and were not retrieved. Their values cannot be compared or validated by this audit. Confirm they are the same high-entropy key, and rotate both together if either may have been exposed.
2. **Secret scan:** the Gitleaks workflow must complete successfully on this branch before declaring Git history clean.
3. **Dependency updates:** Dependabot and CI auditing are enabled; no major/minor dependency upgrade was forced because that could introduce Flutter/Appwrite compatibility regressions. Review and merge its security update PRs.
4. **Rate limiting:** student PIN login uses the `login_attempts` table and an index, while NOVA uses Cloudflare's approximate per-location limiter. Review the Appwrite ingress IP header trust and add a retention/cleanup policy for old `login_attempts` rows. The admin/teacher function has no independently verified global rate limiter.
5. **Database operations:** table permissions are restrictive, but live role-isolation tests are still needed for admin, teacher, parent, and unauthenticated users. Verify that no client SDK can read or write the tables directly.
6. **CORS:** the Worker intentionally does not enable browser CORS and is called server-to-server. The Appwrite project currently has no registered client platforms; this is a native Flutter app. Re-check if a web client is introduced.
7. **XSS/forms:** the reviewed Flutter surfaces render values as text rather than HTML. Continue to avoid HTML/WebView rendering of untrusted school data and keep server-side field allow-lists and length/type checks on every new form.
8. **Production debug mode:** the Android release build type does not enable debuggable mode. Confirm the generated release APK/AAB manifest in CI before distribution.
9. **Manual release checks:** run Flutter analysis/tests and the new security workflow, then perform authenticated end-to-end role tests against a staging dataset before deploying changed Appwrite function code.

## Deployment safety

This branch does not change the deployed Appwrite functions or Cloudflare Worker. Merge/release and deployment are separate actions. Do not deploy the Appwrite function changes until CI passes and the role-isolation tests are completed.
