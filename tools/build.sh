#!/usr/bin/env bash
# Make a stand-alone build that runs without Godot: tools/build.sh linux|windows|flatpak
# Needs Godot 4.8 and its export templates (see README.md). The result goes to build/.
# "flatpak" makes the Linux build and wraps it. It also needs flatpak-builder (or
# org.flatpak.Builder) and org.freedesktop.Platform and Sdk 26.08 from Flathub.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
case "${1:-}" in
  linux|flatpak) preset=Linux; exe=slippery-slope;;
  windows) preset=Windows; exe=SlipperySlope.exe;;
  *) echo "Usage: tools/build.sh linux|windows|flatpak" >&2; exit 2;;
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
elif [ "$1" = linux ]; then
  tar -C build -czf "build/$name.tar.gz" "$name"; echo "build/$name.tar.gz"
else
  id=ca.ministryofinternet.SlipperySlope; bundle="build/slippery-slope-$version-x86_64.flatpak"
  grep -q "<release version=\"$version\"" "flatpak/$id.metainfo.xml" || { echo "Add version $version to flatpak/$id.metainfo.xml first." >&2; exit 1; }
  if command -v flatpak-builder >/dev/null; then builder=(flatpak-builder)
  else
    # The packaged builder looks for the SDK in its own folder unless told where the user's is.
    builder=(flatpak run "--env=FLATPAK_USER_DIR=${FLATPAK_USER_DIR:-$HOME/.local/share/flatpak}" --command=flatpak-builder org.flatpak.Builder)
  fi
  work="$PWD/build/flatpak"; rm -rf "$work"; mkdir -p "$work/files"
  mv "$out" "$work/files/game"; cp assets/icon.svg "flatpak/$id.desktop" "flatpak/$id.metainfo.xml" "$work/files/"
  cp "flatpak/$id.yml" "$work/"
  "${builder[@]}" --user --force-clean --disable-rofiles-fuse --default-branch=stable \
    --state-dir="$work/state" --repo="$work/repo" "$work/app" "$work/$id.yml"
  flatpak build-bundle --arch=x86_64 --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
    "$work/repo" "$bundle" "$id" stable
  echo "$bundle"
fi
