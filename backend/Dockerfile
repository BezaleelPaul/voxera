FROM python:3.12-slim

# espeak-ng provides the offline TTS fallback; everything else (neural
# translation + Google TTS) runs over plain HTTPS, so no heavy local models
# are needed for the hosted demo.
RUN apt-get update && apt-get install -y --no-install-recommends \
    espeak-ng && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app

ENV VOXERA_ENABLE_LLM=0 \
    VOXERA_ENABLE_WEB_TRANSLATE=1 \
    VOXERA_WEB_TIMEOUT=6.0 \
    VOXERA_DB_PATH=:memory: \
    VOXERA_WHISPER_MODEL=base

EXPOSE 8000
CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
