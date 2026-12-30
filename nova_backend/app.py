import os
import secrets
from contextlib import asynccontextmanager
from typing import Any

import faiss
import numpy as np
from fastapi import FastAPI, Header, HTTPException
from huggingface_hub import hf_hub_download
from llama_cpp import Llama
from pydantic import BaseModel, Field
from sentence_transformers import SentenceTransformer

MODEL_REPO = "Qwen/Qwen2.5-0.5B-Instruct-GGUF"
MODEL_FILE = "qwen2.5-0.5b-instruct-q4_k_m.gguf"
API_KEY = os.environ.get("NOVA_API_KEY", "")
MAX_MESSAGE_CHARS = 4000

knowledge = [
    "Artificial intelligence is technology that enables computers to perform tasks requiring human intelligence.",
    "Machine learning is a branch of artificial intelligence that learns patterns from data.",
    "Deep learning uses neural networks with multiple layers.",
    "Quantum computing uses quantum bits called qubits.",
    "A qubit can represent a quantum state involving superposition.",
    "Python is a popular programming language used in artificial intelligence.",
    "The solar system consists of the Sun and the objects gravitationally bound to it.",
    "The human brain contains billions of neurons.",
    "The internet is a global network of connected computer networks.",
    "Photosynthesis allows plants to convert light energy into chemical energy.",
]

model: Llama | None = None
embedding_model: SentenceTransformer | None = None
knowledge_index: faiss.Index | None = None


@asynccontextmanager
async def lifespan(app: FastAPI):
    global model, embedding_model, knowledge_index
    if not API_KEY:
        raise RuntimeError("NOVA_API_KEY must be configured in the hosting environment.")

    model_path = hf_hub_download(
        repo_id=MODEL_REPO,
        filename=MODEL_FILE,
        local_dir="/data/NOVA_GGUF",
    )
    model = Llama(
        model_path=model_path,
        n_ctx=2048,
        n_threads=int(os.environ.get("NOVA_CPU_THREADS", "2")),
        n_batch=256,
        verbose=False,
    )

    embedding_model = SentenceTransformer(
        "sentence-transformers/all-MiniLM-L6-v2"
    )
    vectors = embedding_model.encode(
        knowledge,
        convert_to_numpy=True,
        normalize_embeddings=True,
    ).astype("float32")
    knowledge_index = faiss.IndexFlatIP(vectors.shape[1])
    knowledge_index.add(vectors)
    yield
    model = None
    embedding_model = None
    knowledge_index = None


app = FastAPI(title="NOVA AI 4.0 API", version="1.0.0", lifespan=lifespan)


class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=MAX_MESSAGE_CHARS)
    history: list[dict[str, str]] = Field(default_factory=list, max_length=8)


def retrieve_context(question: str) -> str:
    assert embedding_model is not None and knowledge_index is not None
    vector = embedding_model.encode(
        [question], normalize_embeddings=True
    ).astype("float32")
    scores, indices = knowledge_index.search(vector, 3)
    matches = [
        knowledge[index]
        for score, index in zip(scores[0], indices[0])
        if index >= 0 and float(score) >= 0.20
    ]
    return "\n".join(matches) if matches else "No directly matching stored facts."


@app.get("/health")
def health():
    return {"status": "ok", "service": "NOVA AI 4.0"}


@app.post("/v1/chat")
def chat(
    request: ChatRequest,
    authorization: str | None = Header(default=None),
):
    if not API_KEY or not authorization:
        raise HTTPException(status_code=401, detail="Unauthorized")
    supplied = authorization.removeprefix("Bearer ").strip()
    if not secrets.compare_digest(supplied, API_KEY):
        raise HTTPException(status_code=401, detail="Unauthorized")
    if model is None:
        raise HTTPException(status_code=503, detail="NOVA model is still loading.")

    message = request.message.strip()
    if not message:
        raise HTTPException(status_code=400, detail="Message cannot be empty.")

    recent = request.history[-8:]
    history_text = "\n".join(
        f'{item.get("role", "user")}: {item.get("content", "")[:2000]}'
        for item in recent
        if item.get("role") in {"user", "assistant"}
    )
    context = retrieve_context(message)
    prompt = f"""<|im_start|>system
You are NOVA AI 4.0, a helpful and knowledgeable AI assistant.
Use the supplied knowledge when relevant. Do not claim that retrieved notes prove facts beyond their content.
Give clear, accurate answers. If you are unsure, say so.
<|im_end|>
<|im_start|>user
Relevant knowledge:
{context}

Recent conversation:
{history_text}

Question: {message}
<|im_end|>
<|im_start|>assistant
"""
    result: dict[str, Any] = model(
        prompt,
        max_tokens=180,
        temperature=0.3,
        stop=["<|im_end|>"],
        echo=False,
    )
    answer = result["choices"][0]["text"].strip()
    if not answer:
        raise HTTPException(status_code=502, detail="NOVA returned an empty response.")
    return {"success": True, "answer": answer}
