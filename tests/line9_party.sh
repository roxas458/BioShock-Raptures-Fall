#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
logs="$PWD/check-logs/line9-party"
mkdir -p "$logs"
touch "$logs/.gdignore"
pids=()
cleanup() {
  for pid in "${pids[@]}" "$relay"; do kill "$pid" 2>/dev/null || true; done
}
wait_for() {
  for attempt in {1..300}; do
    if grep -q "$2" "$logs/$1.log" 2>/dev/null; then return; fi
    if ! kill -0 "$3" 2>/dev/null; then break; fi
    sleep .1
  done
  cat "$logs"/*.log
  echo "FAIL waiting for $2"
  exit 1
}
start_player() {
  XDG_DATA_HOME="$logs/$1-profile" godot --headless --max-fps 75 tests/line9_party.tscn -- "$1" >"$logs/$1.log" 2>&1 &
  pids+=("$!")
}
python3 tests/line9_loopback.py >"$logs/latency.log" 2>&1 &
relay=$!
trap cleanup EXIT
wait_for latency 'READY LOOPBACK' "$relay"
start_player host
wait_for host 'READY FOR GUESTS' "${pids[0]}"
start_player client1
start_player client2
wait_for host 'SHIPMENT IN FLIGHT' "${pids[0]}"
start_player relief
result=0
for pid in "${pids[@]}"; do wait "$pid" || result=1; done
kill -TERM "$relay"
wait "$relay" || result=1
trap - EXIT
for role in host client1 client2 relief latency; do
  file="$logs/$role.log"
  tail -n 18 "$file"
  if grep -Eq 'SCRIPT ERROR|^ERROR|^FAIL' "$file"; then result=1; fi
  if [[ "$role" != latency ]] && ! grep -q '^PASS' "$file"; then result=1; fi
done
exit "$result"
