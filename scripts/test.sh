#!/bin/sh
# Runs the engine, level, storage and text tests on macOS, optimised so the level runs stay quick.
set -e
cd "$(dirname "$0")/.."
swift test -c release -Xswiftc -enable-testing "$@"
