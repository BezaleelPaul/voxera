# syntax=docker/dockerfile:1

# Build the Flutter web application.
FROM ghcr.io/cirruslabs/flutter:stable AS frontend-build
WORKDIR /workspace/frontend
COPY frontend/pubspec.yaml frontend/pubspec.lock* ./
RUN flutter pub get
COPY frontend/ ./
RUN flutter build web --release \
    --dart-define=VOXERA_API_URL= \
    --dart-define=VOXERA_WS_URL=

# Run the API and serve the compiled Flutter application from the same origin.
FROM python:3.12-slim AS runtime
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8000 \
    VOXERA_ENABLE_LLM=0 \
    VOXERA_ENABLE_WEB_TRANSLATE=1 \
    VOXERA_WEB_TIMEOUT=6.0 \
    VOXERA_DB_PATH=:memory: \
    VOXERA_WHISPER_MODEL=tiny

RUN apt-get update && apt-get install -y --no-install-recommends \
    espeak-ng ffmpeg curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY backend/requirements.txt ./requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

COPY backend/app ./app
COPY --from=frontend-build /workspace/frontend/build/web /frontend/build/web

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)" || exit 1

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
