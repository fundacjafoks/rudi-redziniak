#!/usr/bin/env bash
set -euo pipefail

if [[ "$#" -ne 3 ]]; then
  echo "Usage: $0 <res://test.gd> <success-marker> <log-file>" >&2
  exit 2
fi

: "${GODOT_BIN:?GODOT_BIN must point to the Godot executable}"
TEST_SCRIPT="$1"
SUCCESS_MARKER="$2"
LOG_FILE="$3"

"$GODOT_BIN" --headless --path . --script "$TEST_SCRIPT" 2>&1 | tee "$LOG_FILE"

if grep -E "SCRIPT ERROR:|Parse Error:|Failed to load script|Failed to create an autoload|ERROR:" "$LOG_FILE"; then
  echo "Godot reported a script or runtime error while running $TEST_SCRIPT." >&2
  exit 1
fi

if ! grep -Fq "$SUCCESS_MARKER" "$LOG_FILE"; then
  echo "Missing success marker '$SUCCESS_MARKER' in $LOG_FILE." >&2
  exit 1
fi
