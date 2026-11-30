#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "Starting VOXERA Adaptive Multimodal Backend..."

export VOXERA_ENABLE_LLM="${VOXERA_ENABLE_LLM:-1}"
export VOXERA_ENABLE_WEB_TRANSLATE="${VOXERA_ENABLE_WEB_TRANSLATE:-1}"
export VOXERA_WEB_TIMEOUT="${VOXERA_WEB_TIMEOUT:-6.0}"
export VOXERA_LLM_URL="${VOXERA_LLM_URL:-http://127.0.0.1:11434/v1/chat/completions}"
export VOXERA_LLM_MODEL="${VOXERA_LLM_MODEL:-qwen2.5:3b}"
export VOXERA_LLM_FALLBACK_MODEL="${VOXERA_LLM_FALLBACK_MODEL:-qwen2.5:1.5b}"
export VOXERA_LLM_TIMEOUT="${VOXERA_LLM_TIMEOUT:-20.0}"
export VOXERA_WHISPER_MODEL="${VOXERA_WHISPER_MODEL:-small}"

cd "$ROOT_DIR/backend"
exec python3 -m uvicorn app.main:app --host 0.0.0.0 --port "${PORT:-8000}"
