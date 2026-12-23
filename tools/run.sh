#!/usr/bin/env bash
# Run the game in the private compositor, silently, with a hard limit. Usage: tools/run.sh SECONDS args...
cd "$(dirname "$0")/.."; t=$1; shift
exec timeout -k 3 "$t" tools/headless.sh godot --path . --display-driver wayland --audio-driver Dummy "$@" 2>&1
