#!/bin/sh
# Run TLC on one PipCount TLA+ model.
#   verification/tlc.sh <model-dir> [config.cfg]
# Default config: the model's own <Spec>.cfg (every rule, findings included).
# Exit 0 = every rule in the .cfg holds. Exit non-zero = a rule breaks (TLC
# prints the shortest counterexample) or the model has an error.
# Tools: TLC 1.7.4 and Temurin 25, pinned and installed through mise.
set -eu
TLC_TOOL='http:tla2tools[url=https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar,checksum=sha256:936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88]@1.7.4'
JAVA_TOOL='java@temurin-25'
command -v mise >/dev/null || { echo "install mise first: brew install mise" >&2; exit 127; }
dir=$(cd "$1" && pwd)
spec=$(cd "$dir" && ls *.tla | head -1)
cfg=${2:-${spec%.tla}.cfg}
mise install -q "$JAVA_TOOL" "$TLC_TOOL" >/dev/null 2>&1 || true
jar="$(mise where "$TLC_TOOL")/tla2tools.jar"
java="$(mise which java --tool "$JAVA_TOOL")"
meta=$(mktemp -d)
trap 'rm -rf "$meta"' EXIT
cd "$dir"
exec "$java" -XX:+UseParallelGC -cp "$jar" tlc2.TLC -workers auto -metadir "$meta" -cleanup \
  -config "$cfg" "$spec"
