#!/usr/bin/env bash
# Make a stand-alone build that runs without Godot: tools/build.sh linux|windows
# Needs Godot 4.8 and its export templates (see README.md). The result goes to build/.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
case "${1:-}" in
  linux) preset=Linux; exe=slippery-slope;;
  windows) preset=Windows; exe=SlipperySlope.exe;;
  *) echo "Usage: tools/build.sh linux|windows" >&2; exit 2;;
esac
godot=${GODOT:-$(command -v godot4 || command -v godot || true)}
[ -n "$godot" ] || { echo "Godot 4.8 was not found. Install it, or set GODOT=/path/to/godot" >&2; exit 1; }
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
name="slippery-slope-$version-$1-x86_64"; out="build/$name"
rm -rf "$out"; mkdir -p "$out/licences"; touch build/.gdignore
"$godot" --headless --path . --import >/dev/null 2>&1
"$godot" --headless --path . --export-release "$preset" "$PWD/$out/$exe" 2>&1 | grep -E 'ERROR|WARNING' || true
[ -s "$out/$exe" ] || { echo "The export failed. Are the Godot 4.8 export templates installed? See README.md." >&2; exit 1; }
"$godot" --headless --path . --script tools/notices.gd -- "$PWD/$out/licences/Godot.txt" >/dev/null 2>&1
[ -s "$out/licences/Godot.txt" ] || { echo "Could not write the licence notices." >&2; exit 1; }
cp LICENSE "$out/LICENSE.txt"; cp fonts/*-OFL.txt "$out/licences/"
if [ "$1" = windows ]; then
  sed 's/$/\r/' tools/windows-readme.txt > "$out/README.txt"
  (cd build && rm -f "$name.zip" && zip -qr9 "$name.zip" "$name"); echo "build/$name.zip"
else
  tar -C build -czf "build/$name.tar.gz" "$name"; echo "build/$name.tar.gz"
fi
