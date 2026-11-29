#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "Starting VOXERA Adaptive Multimodal Backend..."

export VOXERA_ENABLE_LLM="${VOXERA_ENABLE_LLM:-1}"
export VOXERA_LLM_URL="${VOXERA_LLM_URL:-http://127.0.0.1:11434/v1/chat/completions}"
export VOXERA_LLM_MODEL="${VOXERA_LLM_MODEL:-voxera-indic:custom}"
export VOXERA_LLM_FALLBACK_MODEL="${VOXERA_LLM_FALLBACK_MODEL:-thinkingpods:custom}"
export VOXERA_LLM_TIMEOUT="${VOXERA_LLM_TIMEOUT:-12.0}"

cd "$ROOT_DIR/backend"
exec python3 -m uvicorn app.main:app --host 0.0.0.0 --port "${PORT:-8000}"
