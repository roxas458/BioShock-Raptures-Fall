#!/usr/bin/env bash
# Run after the initial Godot import. Use a fresh loopback port 24558.
set -eu
cd "$(dirname "$0")/.."
logs=$(mktemp -d)
echo "Logs in $logs"
# Never write test saves to the player's profile.
export XDG_DATA_HOME="${RF_TEST_DATA:-$logs/profile}"
pids=()
options=()
if [[ "${1:-}" = convoy ]]; then options=(--fixed-fps 60 --max-fps 290); fi
for role in host client client client; do
  godot --headless "${options[@]}" tests/runner.tscn -- "$role" "$@" >"$logs/$role-${#pids[@]}.log" 2>&1 &
  pids+=("$!")
  if [ "$role" = host ]; then
    # Scene construction and navmesh baking may outlast a fixed sleep on a busy runner.
    for attempt in {1..300}; do
      if grep -q 'READY FOR GUESTS' "$logs/host-0.log"; then break; fi
      if ! kill -0 "${pids[0]}" 2>/dev/null; then cat "$logs/host-0.log"; exit 1; fi
      sleep .1
    done
  fi
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
for file in "$logs"/*.log; do
  tail -n 40 "$file"
  if grep -Eq 'ERROR|FAIL|SCRIPT ERROR' "$file" || ! grep -q 'PASS' "$file"; then status=1; fi
done
exit "$status"
