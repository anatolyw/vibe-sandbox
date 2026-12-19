#!/usr/bin/env bash
set -euo pipefail

# ---------- Configuration ----------

HAMMERSPOON_APP="/Applications/Hammerspoon.app"
TOKEN_FILE="$HOME/.hammerspoon/opencode-notifier.token"
HEALTH_URL="http://localhost:37421/health"

# ---------- Platform check ----------

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Skipping macOS notification service."
    exit 0
fi

# ---------- Installation check ----------

if [[ ! -d "$HAMMERSPOON_APP" ]]; then
    echo "Hammerspoon is not installed."
    echo "Install: brew install --cask hammerspoon"
    exit 0
fi

# ---------- Start Hammerspoon ----------

if pgrep -x Hammerspoon >/dev/null 2>&1; then
    echo "Hammerspoon is already running."
else
    echo "Starting Hammerspoon..."
    open -a Hammerspoon
fi

# ---------- Authentication check ----------

if [[ ! -r "$TOKEN_FILE" ]]; then
    echo "OpenCode notification token is missing."
    exit 0
fi

# ---------- Health check ----------

echo "Checking OpenCode notification service..."

if curl --silent --fail \
    --retry 5 \
    --retry-connrefused \
    --retry-delay 1 \
    --connect-timeout 2 \
    --max-time 3 \
    -H "Authorization: Bearer $(cat "$TOKEN_FILE")" \
    "$HEALTH_URL" \
    >/dev/null 2>&1; then

    echo "OpenCode notification service: RUNNING"
else
    echo "OpenCode notification service: OFFLINE"
    echo "Check the Hammerspoon menu bar."
fi