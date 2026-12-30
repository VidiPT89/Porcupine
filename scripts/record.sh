#!/bin/sh
# Searches again for a run through every level and to every spark, and stores them for the tests.
# Needed after any change to the engine or to a level. Pass a level id, or several separated by commas, to redo just those.
set -e
cd "$(dirname "$0")/.."
if [ -n "$1" ]; then export PORCUPINE_ONLY="$1"; fi
PORCUPINE_RECORD=1 swift test -c release -Xswiftc -enable-testing --filter testRecordRuns 2>&1 | grep -E "RECORDED|FAILED|error" || true
