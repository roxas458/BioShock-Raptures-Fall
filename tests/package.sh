#!/usr/bin/env bash
# Templates must match the installed Godot release.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
touch build/.gdignore
godot --headless --single-threaded-scene --import
godot --headless --export-release "Windows Desktop" build/RapturesFall.exe
godot --headless --script tests/licenses.gd
printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" "%%~dp0RapturesFall.exe" --rendering-method gl_compatibility\r\n' >build/Compatibility.bat
bash tests/bundle.sh "$@"
