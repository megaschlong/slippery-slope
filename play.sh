#!/usr/bin/env bash
# Start Slippery Slope. Needs Godot 4.8 or newer; runs as the normal user.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
godot=${GODOT:-$(command -v godot4 || command -v godot)}
[ -n "$godot" ] || { echo "Godot 4 was not found. Install it, or run: GODOT=/path/to/godot ./play.sh" >&2; exit 1; }
# First run only: build Godot's import cache.
[ -f .godot/global_script_class_cache.cfg ] || "$godot" --headless --path . --import >/dev/null 2>&1
exec "$godot" --path . "$@"
