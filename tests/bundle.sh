#!/usr/bin/env bash
# Package the exact EXE and data file that were smoke tested.
set -eu
cd "$(dirname "$0")/.."
prefix=RapturesFall-0.4.0-Line9
extras=(LICENSE LINE9.md README.md ENGLISH.md CHANGELOG.md ROADMAP.md THIRD_PARTY.md assets/fonts/*-OFL.txt docs/screens/*.png docs/screens/*-Line9*.jpg)
base=(RapturesFall.exe Compatibility.bat Godot-Licenses.txt)
# Keep fresh archives so a renamed screenshot or an old PCK cannot survive an update.
temp=$(mktemp -d "$PWD/build/bundle.XXXXXX")
trap 'rmdir "$temp" 2>/dev/null || true' EXIT
(
    cd build
    zip -q "$temp/$prefix-win64.zip" "${base[@]}" RapturesFall.pck
    if [[ "${1:-}" = split ]]; then
        zip -q "$temp/$prefix-1-Game.zip" "${base[@]}"
        zip -q "$temp/$prefix-2-Data.zip" RapturesFall.pck
    fi
)
zip -q "$temp/$prefix-win64.zip" "${extras[@]}"
if [[ "${1:-}" = split ]]; then
    zip -q "$temp/$prefix-1-Game.zip" "${extras[@]}"
fi
for file in "$temp"/*.zip; do
    unzip -tq "$file"
    mv "$file" build/
done
