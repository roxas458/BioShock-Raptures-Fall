#!/usr/bin/env bash
# Produce a portable change set. Never switch, stage or rewrite the working tree.
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:?Specify the output folder outside the game}"
mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
base=88cd3915136a9d874a5fde062b73887b879fac05
campaign=8422f672424bf3adad0f2532349fd6773050bee1
paths=(line9 game/combat.gd game/effects.gd game/session.gd world/meridian.gd i18n/en.po 'tests/line9*.gd' 'tests/line9*.tscn' tests/line9_party.sh tests/line9_loopback.py)
git diff --full-index --binary "$base" HEAD -- "${paths[@]}" > "$dest/Line9.patch"
test -s "$dest/Line9.patch"
temp=$(mktemp -d)
export GIT_INDEX_FILE="$temp/sandbox.index"
for rev in "$base" "$campaign"; do
  git read-tree "$rev"
  git apply --cached --check --whitespace=error "$dest/Line9.patch"
  git apply --cached "$dest/Line9.patch"
  git diff --cached --check "$rev"
  if [[ "$rev" == "$base" ]]; then git diff --cached --exit-code HEAD -- "${paths[@]}"; fi
  git apply --cached --reverse "$dest/Line9.patch"
  test "$(git write-tree)" = "$(git rev-parse "$rev^{tree}")"
  echo "PASS Line 9 applies and reverses exactly on $rev"
done
cp LINE9.md tooling/preserve_workspace.py "$dest/"
git rev-parse HEAD > "$dest/source-commit.txt"
(cd "$dest" && sha256sum Line9.patch LINE9.md preserve_workspace.py source-commit.txt > CHECKSUMS.txt)
