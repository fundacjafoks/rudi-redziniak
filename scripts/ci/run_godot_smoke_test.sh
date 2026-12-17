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

# Capture Godot's exit code without allowing set -e to skip log validation.
set +e
timeout --signal=TERM --kill-after=10s 180s "$GODOT_BIN" --headless --path . --script "$TEST_SCRIPT" 2>&1 | tee "$LOG_FILE"
GODOT_EXIT=${PIPESTATUS[0]}
set -e

if grep -E "SCRIPT ERROR:|Parse Error:|Failed to load script|Failed to create an autoload" "$LOG_FILE"; then
  echo "Godot reported a script or resource-loading error while running $TEST_SCRIPT." >&2
  exit 1
fi

# Godot 4.8's headless Dummy renderer may report these backend RID classes
# during process teardown. No other ERROR line is ignored.
if grep -E "ERROR:" "$LOG_FILE" \
  | grep -Ev "ERROR: [0-9]+ RID allocations of type 'PN13RendererDummy14TextureStorage12DummyTextureE' were leaked at exit\.|ERROR: [0-9]+ RID allocations of type 'PN18TextServerAdvanced12FontAdvancedE' were leaked at exit\."; then
  echo "Godot reported a runtime error while running $TEST_SCRIPT." >&2
  exit 1
fi

if ! grep -Fq "$SUCCESS_MARKER" "$LOG_FILE"; then
  echo "Missing success marker '$SUCCESS_MARKER' in $LOG_FILE." >&2
  exit 1
fi

# A non-zero exit is accepted only if a successful marker was printed and
# the log contains one of the explicitly allowlisted headless teardown RID errors.
if [[ "$GODOT_EXIT" -ne 0 ]]; then
  if ! grep -Eq "ERROR: [0-9]+ RID allocations of type '(PN13RendererDummy14TextureStorage12DummyTextureE|PN18TextServerAdvanced12FontAdvancedE)' were leaked at exit\\." "$LOG_FILE"; then
    echo "Godot exited with status $GODOT_EXIT without an approved headless teardown diagnostic." >&2
    exit "$GODOT_EXIT"
  fi
  echo "Accepted Godot headless renderer teardown diagnostics after successful smoke test."
fi
