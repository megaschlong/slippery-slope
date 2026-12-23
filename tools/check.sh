#!/usr/bin/env bash
cd "$(dirname "$0")/.."; timeout 45 godot --headless --path . res://tools/check.tscn 2>&1 | grep -E 'ERROR|BAD|check:|  at: GDS' | awk '!s[$0]++' | head -${1:-24}
