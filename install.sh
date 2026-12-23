#!/usr/bin/env bash
# Build the game and install it for the current user. It runs on the installed Godot 4.8,
# so it needs no export templates and no root.
#   ./install.sh             install under ~/.local (or PREFIX=/some/where ./install.sh)
#   ./install.sh --remove    remove it again; saved games are kept
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
prefix=${PREFIX:-$HOME/.local}
share="$prefix/share/slippery-slope"; bin="$prefix/bin/slippery-slope"
desktop="$prefix/share/applications/slippery-slope.desktop"
icon="$prefix/share/icons/hicolor/scalable/apps/slippery-slope.svg"
if [ "${1:-}" = --remove ]; then
  rm -f "$bin" "$desktop" "$icon" "$share/slippery-slope.pck" "$share/LICENSE" "$share"/*-OFL.txt
  rmdir "$share" 2>/dev/null || true
  echo "Removed from $prefix."; exit 0
fi
godot=${GODOT:-$(command -v godot4 || command -v godot || true)}
[ -n "$godot" ] || { echo "Godot 4.8 was not found. Install it, or run: GODOT=/path/to/godot ./install.sh" >&2; exit 1; }
godot=$(readlink -f "$(command -v "$godot")")
case "$("$godot" --version)" in
  4.[89].*|4.[1-9][0-9].*) ;;
  *) echo "This needs Godot 4.8 or a later 4.x; found $("$godot" --version)." >&2; exit 1;;
esac
echo "Building..."
mkdir -p build; touch build/.gdignore; rm -f build/slippery-slope.pck
"$godot" --headless --path . --import >/dev/null 2>&1
"$godot" --headless --path . --export-pack Linux "$PWD/build/slippery-slope.pck" >build/install.log 2>&1 || true
[ -s build/slippery-slope.pck ] || { echo "The build failed; see build/install.log" >&2; exit 1; }
install -Dm644 build/slippery-slope.pck "$share/slippery-slope.pck"
install -m644 LICENSE fonts/*-OFL.txt "$share/"
install -Dm644 assets/icon.svg "$icon"
mkdir -p "$(dirname "$bin")" "$(dirname "$desktop")"
printf '#!/bin/sh\nexec "%s" --main-pack "%s" "$@"\n' "$godot" "$share/slippery-slope.pck" > "$bin"; chmod 755 "$bin"
cat > "$desktop" <<D
[Desktop Entry]
Type=Application
Name=Slippery Slope
Comment=Ninjas vs pirates vs paperwork
Exec="$bin"
Icon=$icon
Categories=Game;AdventureGame;
D
echo "Installed. Start it from your applications menu, or run: $bin"
