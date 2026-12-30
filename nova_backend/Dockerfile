FROM python:3.11-slim

ENV PYTHONUNBUFFERED=1 \
    HF_HOME=/data/huggingface \
    CMAKE_ARGS="-DGGML_CUDA=OFF" \
    NOVA_CPU_THREADS=2

WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends build-essential cmake && rm -rf /var/lib/apt/lists/*
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .
EXPOSE 7860
CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "7860"]
