#!/usr/bin/env bash
# Templates must match the installed Godot release.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/assets/fonts
touch build/.gdignore
godot --headless --import
godot --headless --export-release "Windows Desktop" build/RapturesFall.exe
godot --headless --script tests/licenses.gd
cp LICENSE README.md ENGLISH.md CHANGELOG.md ROADMAP.md THIRD_PARTY.md build/
cp assets/fonts/*-OFL.txt build/assets/fonts/
mkdir -p build/docs/screens
cp docs/screens/*.png build/docs/screens/
cd build
printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" "%%~dp0RapturesFall.exe" --rendering-method gl_compatibility\r\n' >Compatibility.bat
zip -q -FS RapturesFall-0.2.0-win64.zip RapturesFall.exe RapturesFall.pck Compatibility.bat \
    LICENSE README.md ENGLISH.md CHANGELOG.md ROADMAP.md THIRD_PARTY.md Godot-Licenses.txt assets/fonts/*.txt docs/screens/*.png
