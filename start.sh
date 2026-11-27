#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "Starting VOXERA Adaptive Multimodal Backend..."
cd "$ROOT_DIR/backend"
exec python3 -m uvicorn app.main:app --host 0.0.0.0 --port "${PORT:-8000}"
