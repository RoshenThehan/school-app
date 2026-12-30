# NOVA AI 4.0 backend

This service extracts the notebook's fast NOVA 4.0 path into a deployable API:
Qwen 2.5 0.5B Instruct GGUF through llama.cpp, plus the notebook's
MiniLM + FAISS retrieval stage.

## Host the model API

Create a Docker-based Hugging Face Space and upload this folder's contents.
Set the Space secret `NOVA_API_KEY` to a long random value. Keep it private.
The first start downloads the approximately 491 MB GGUF model and the
MiniLM embedding model. CPU inference is expected to be modest in speed.

The API exposes:
- `GET /health`
- `POST /v1/chat` with JSON `{"message":"...","history":[]}`

All chat calls require `Authorization: Bearer <NOVA_API_KEY>`.
The service does not write prompts or conversation history to disk. The app
sends up to the latest eight role/content entries with each request.

## Connect through Appwrite

Create an Appwrite Function with ID `nova-chat`, Node.js 22 runtime,
entrypoint `src/main.js`, and the files in `../appwrite-function`.
Configure these function environment variables:
- `NOVA_BACKEND_URL`: the deployed Space URL, for example
  `https://YOUR-SPACE.hf.space`
- `NOVA_BACKEND_KEY`: exactly the same secret as the Space's `NOVA_API_KEY`

Allow execution by the app's intended audience in Appwrite Function permissions.
The Flutter app calls this Appwrite function; the model key is never embedded
in the APK. Do not put school records, passwords, PINs, or other confidential
information into NOVA prompts. Add authenticated access and rate limits before
opening the service to a wider school audience.

## Important

This is a deployment-ready starting point, not a deployed service. The Space
and Appwrite Function must be created/deployed in their respective accounts.
Do not use the temporary Gradio URL from the Colab notebook as the production
backend.
