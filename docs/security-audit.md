# Security audit — Bandagiriya National School

**Review date:** 2026-12-31  
**Scope:** release/one-app-four-portals source, live Appwrite project metadata, and the deployed Cloudflare Worker bindings.

This is a static code and configuration review, not a penetration test or a guarantee that the deployed system is vulnerability-free.

## Changes in this pull request

- Student API responses now use an explicit safe projection. `PinHash` is not returned by administrator student listings, teacher student listings, or student create/update responses.
- The administrator function rejects non-POST requests.
- Student result login rejects oversized or malformed JSON requests and accepts only the known scrypt parameters and expected salt/hash lengths.
- Android disables application backup and cleartext HTTP traffic; the release build explicitly disables debugging.
- Git ignores local environment files, Android signing credentials, service-account files, and private key files.
- Added Gitleaks history scanning, CodeQL JavaScript/TypeScript analysis, Flutter analysis/tests, dependency review and npm production dependency auditing.
- Added weekly Dependabot checks for Flutter packages, the Appwrite function's npm dependency, and GitHub Actions.
- Added Node.js unit tests for administrator/teacher/parent action separation, unknown-role denial, parent-child UID matching, and active teacher assignment matching. These tests are wired into the security workflow.

## Controls observed

- Administrator, teacher, and parent requests are authenticated against Appwrite user JWTs and checked against server-side role records.
- Teacher actions are checked against active class/section/subject assignments; parent record access is checked against the authenticated user's linked children.
- Parent result queries filter to published marks and return an allow-listed projection.
- Student PINs are stored as salted scrypt hashes and compared with `timingSafeEqual`.
- The Cloudflare Worker checks the `X-NOVA-Key` secret, bounds request size and message length, applies a per-actor rate-limiter binding, and emits restrictive security headers.
- All seven Appwrite tables currently report empty table-level permission arrays. Keep them empty; do not grant broad client access.
- The Appwrite administrator function is enabled/live and limited to authenticated users. The student result function is enabled/live with public execution, expected for the admission-number/PIN flow.
- The Worker has `AI`, `NOVA_API_KEY` (secret text), and `NOVA_RATE_LIMITER` bindings.

## Remaining verification and operational actions

1. Secret values are write-only and were not retrieved. `NOVA_BACKEND_KEY` is configured as an Appwrite secret variable and `NOVA_API_KEY` exists as a Cloudflare secret binding. Confirm they contain the same high-entropy key without exposing either; rotate both together if exposure is suspected.
2. Gitleaks must complete successfully before declaring Git history clean.
3. Dependabot and CI auditing are enabled, but dependency versions were not force-upgraded to avoid untested Flutter/Appwrite compatibility regressions. Review security update PRs.
4. Student PIN login uses the `login_attempts` table and an index; NOVA uses Cloudflare's approximate per-location limiter. Review trust in the Appwrite ingress IP header and add a retention/cleanup policy for old login-attempt rows. No independently verified global rate limiter was found for the administrator/teacher function.
5. The new automated tests cover authorization-policy boundaries and ownership/assignment predicates. They do not replace authenticated end-to-end tests against disposable staging accounts. Complete those tests for administrator, teacher, parent, student, and unauthenticated access, and verify that no client SDK can read or write the tables directly.
6. The Worker intentionally has no browser CORS allowance and is called server-to-server. The Appwrite project has no registered client platforms; this is currently a native Flutter app.
7. The reviewed Flutter surfaces render untrusted values as text rather than HTML. Avoid HTML/WebView rendering of untrusted school data and keep server-side field allow-lists and length/type checks on new forms.
8. Appwrite's password minimum is 8 characters. Its compromised-password policy is enabled, but enforcement for users and sessions is false. MFA factors are available but not mandatory. Session duration is 31,536,000 seconds (one year). Plan a tested policy change to require administrator MFA and shorten sessions; these account-wide policies were not changed in this branch to avoid interrupting existing staff access.
9. Confirm the generated release APK/AAB manifest in CI and run authenticated end-to-end tests against staging data before deploying changed Appwrite function code.

## Deployment safety

This branch does not change the deployed Appwrite functions or Cloudflare Worker. Merge/release and deployment are separate actions. Do not deploy the Appwrite function changes until CI passes and role-isolation tests are completed.
