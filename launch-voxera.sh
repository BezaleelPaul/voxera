#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="/home/bezaleelpaul/Projects/voxera"
BUNDLE_BIN="$ROOT_DIR/frontend/build/linux/x64/release/bundle/frontend"

# Start backend in background if port 8000 is not already listening
if ! curl -sf http://127.0.0.1:8000/api/health >/dev/null 2>&1 && ! curl -sf http://127.0.0.1:8000/ >/dev/null 2>&1; then
  nohup "$ROOT_DIR/start.sh" >/tmp/voxera-backend.log 2>&1 &
  for _ in $(seq 1 20); do
    if curl -sf http://127.0.0.1:8000/ >/dev/null 2>&1; then
      break
    fi
    sleep 0.3
  done
fi

exec "$BUNDLE_BIN" "$@"
