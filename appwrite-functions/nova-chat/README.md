# Appwrite NOVA proxy function

Create an Appwrite Function in the existing **School App** project:

- Function ID: `nova-chat`
- Runtime: Node.js 22
- Entrypoint: `src/main.js`
- Build commands: none
- Add the files in this folder as the function source.
- Add environment variables:
  - `NOVA_BACKEND_URL`: deployed NOVA model API base URL
  - `NOVA_BACKEND_KEY`: private API key matching the model API's `NOVA_API_KEY`
- Set execution permissions to the intended app audience, then deploy.

The Flutter app invokes this function ID through the Appwrite SDK. The model API key is stored only in Appwrite Function environment variables and is not compiled into the Android APK.

Do not deploy this function until the model API is deployed and both environment variables are configured. Never commit either secret to GitHub.


## Current Appwrite project capacity

The connected School App project currently has two Functions already in use: `student-result-login` and `admin-role-check`. Appwrite rejected creation of a third Function because the current plan's function limit has been reached. Do not delete or overwrite either existing function. The NOVA gateway can be deployed after upgrading the plan or after a safe consolidation plan is reviewed and tested.
