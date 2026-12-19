#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# Ensure the agent home directory exists and is writable by the container user
mkdir -p .vibe-home

# OpenCode persistence dirs (mounted into the container; must exist before compose up)
mkdir -p \
  .vibe-home/searxng \
  .vibe-home/opencode/config \
  .vibe-home/opencode/share \
  .vibe-home/opencode/state \
  .vibe-home/opencode/cache \
  .vibe-home/opencode/plan

chmod -R u+rwX .vibe-home

# ---------- Start notification service ----------

./scripts/start-notifier.sh || \
    echo "WARNING: Notification service startup failed."

# ---------- Prepare Dockerfile ----------

echo "Copying Python Dev Dockerfile to dockerfiles/Dockerfile..."
cp ./dockerfiles/Dockerfile.python-3-14 ./dockerfiles/Dockerfile

# ---------- Start Docker ----------

echo "Starting vibe container (build if needed)..."
docker compose up -d --build

echo "Container started. Enter with:  docker compose exec vibe zsh"
