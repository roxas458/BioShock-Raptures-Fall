#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
logs=$(mktemp -d)
echo "Logs in $logs"
opt=${1:-lan}
net=""
if [ "$opt" = loss ]; then
  python3 tests/link.py >"$logs/link" 2>&1 &
  net=$!
  trap 'kill "$net" 2>/dev/null || true' EXIT
fi
pids=()
for slot in 0 1 2 3; do
  if [ "$slot" = 1 ] || [ "$slot" = 3 ]; then
    wait_for="READY FOR GUESTS"
    if [ "$slot" = 3 ]; then wait_for="LATE GUEST MAY JOIN"; fi
    for attempt in {1..600}; do
      if grep -q "$wait_for" "$logs/0.log"; then break; fi
      if ! kill -0 "${pids[0]}" 2>/dev/null; then head "$logs/0.log"; exit 1; fi
      sleep .1
    done
  fi
  XDG_DATA_HOME="$logs/profile-$slot" timeout 255 godot --headless tests/survival.tscn -- party "$opt" "$slot" >"$logs/$slot.log" 2>&1 &
  pids+=("$!")
  if [ "$slot" = 1 ]; then sleep 1; fi
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
if [ "$net" ]; then kill "$net"; wait "$net"; trap - EXIT; cat "$logs/link"; fi
for file in "$logs"/*.log; do
  tail -n 19 "$file"
  if grep -Eq 'ERROR|FAIL' "$file" || ! grep -q 'PASS  Roster' "$file"; then status=1; fi
done
exit "$status"
