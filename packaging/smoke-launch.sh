#!/bin/bash
# Starts a built app and fails if it quits within $SECONDS_ALIVE seconds:
# a packaged app that cannot start (v1.9.0 quit on its command line) dies
# at once. Prints the app's output on failure, then stops it either way.
# Usage: packaging/smoke-launch.sh <app executable>
set -uo pipefail
APP="$1"
SECONDS_ALIVE="${SECONDS_ALIVE:-20}"
LOG="$(mktemp)"

"$APP" >"$LOG" 2>&1 &
PID=$!
sleep "$SECONDS_ALIVE"
if ! kill -0 "$PID" 2>/dev/null; then
  wait "$PID"; STATUS=$?
  echo "The app quit within $SECONDS_ALIVE s (exit $STATUS). Its output:"
  head -200 "$LOG"
  exit 1
fi
kill "$PID" 2>/dev/null
echo "The app was still running after $SECONDS_ALIVE s"
