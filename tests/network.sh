#!/usr/bin/env bash
# Run after the initial Godot import. Use a fresh loopback port 24558.
set -eu
cd "$(dirname "$0")/.."
logs=$(mktemp -d)
echo "Logs in $logs"
pids=()
for role in host client client client; do
  godot --headless tests/runner.tscn -- "$role" >"$logs/$role-${#pids[@]}.log" 2>&1 &
  pids+=("$!")
  if [ "$role" = host ]; then sleep 1.5; fi
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
for file in "$logs"/*.log; do
  head -n 40 "$file"
  if grep -Eq 'ERROR|FAIL|SCRIPT ERROR' "$file" || ! grep -q 'PASS' "$file"; then status=1; fi
done
exit "$status"
