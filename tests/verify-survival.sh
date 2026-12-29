#!/usr/bin/env bash
# Keep test accounts separate from the player's save files.
set -euo pipefail
cd "$(dirname "$0")/.."
logs="$PWD/check-logs"
mkdir -p "$logs"
touch "$logs/.gdignore"
export XDG_DATA_HOME="$logs/profile"
run() {
  local name="$1"
  shift
  timeout 300 "$@" 2>&1 | tee "$logs/$name.log"
  if grep -qE 'SCRIPT ERROR:|^ERROR:|^FAIL ' "$logs/$name.log"; then return 1; fi
  if [[ "$name" != import ]]; then grep -q '^PASS' "$logs/$name.log"; fi
}
run import godot --headless --single-threaded-scene --import
run catalog python3 tests/catalog.py
run polish env XDG_DATA_HOME="$logs/polish-profile" CHECK_SKINS=1 godot --headless --fixed-fps 60 tests/polish.tscn
run line9-stock godot --headless --script tests/line9_stock.gd
run line9 godot --headless --fixed-fps 60 tests/line9.tscn
run line9-network bash tests/line9_party.sh
for test in mechanics persistence trial; do
  run "$test" godot --headless --fixed-fps 60 tests/runner.tscn -- "$test"
done
if [[ -f tests/survival.tscn ]]; then
  run smooth env CHECK_SKINS=1 godot --headless --fixed-fps 60 tests/survival.tscn -- smooth
  run skins env CHECK_SKINS=1 godot --headless --fixed-fps 60 tests/survival.tscn -- skins
  run timing env CHECK_SKINS=1 godot --headless --fixed-fps 60 tests/survival.tscn -- timing
  run reloads env CHECK_SKINS=1 godot --headless --fixed-fps 60 tests/survival.tscn -- reloads
  run gunner env CHECK_SKINS=1 godot --headless --fixed-fps 60 tests/survival.tscn -- gunner
  for test in features upgrades garden lyre grounding guarding squad patrol; do
    run "$test" godot --headless --fixed-fps 60 tests/survival.tscn -- "$test"
  done
  if [[ -f tests/party.sh ]]; then run party bash tests/party.sh loss; fi
fi
