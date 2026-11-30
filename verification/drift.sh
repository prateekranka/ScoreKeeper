#!/bin/sh
# List covered Swift files that changed since the model was last confirmed.
#   verification/drift.sh <model-dir>
# Reads <model-dir>/coverage.txt ("<git blob hash> <path>", paths from the repo root).
# No output = the model was confirmed against exactly these file contents.
set -eu
dir=$(cd "$1" && pwd); root=$(git -C "$dir" rev-parse --show-toplevel)
while read -r hash path; do
  now=$(git -C "$root" hash-object "$path" 2>/dev/null || echo missing)
  [ "$now" = "$hash" ] || echo "changed: $path"
done < "$dir/coverage.txt"
