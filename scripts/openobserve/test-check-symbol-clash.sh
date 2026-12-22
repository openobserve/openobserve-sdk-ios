#!/usr/bin/env bash
# Self-test of the weak-symbol pass in check-symbol-clash.sh (issue #18347). Builds small objects
# with clang++ (no Xcode project needed) and checks the gate's verdict on each pair.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"
GATE=scripts/openobserve/check-symbol-clash.sh
FIX=scripts/openobserve/tests/symbol-clash
CXX="clang++ -std=c++17 -O0 -c"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/narrow" "$TMP/wide" "$TMP/prefixed" "$TMP/real"

$CXX "$FIX/global_tags.cpp" -o "$TMP/narrow/a.o"
$CXX -DWIDE_LAYOUT "$FIX/global_tags.cpp" -o "$TMP/wide/b.o"
$CXX "$FIX/prefixed_tags.cpp" -o "$TMP/prefixed/c.o"
$CXX -I OpenObserveProfiling/Mach/include OpenObserveProfiling/Mach/mach_sampling_profiler.cpp -o "$TMP/real/mach_sampling_profiler.o"

FAILED=0
expect() { # <expected exit> <label> <dirA> <dirB>
  local want=$1 label=$2; shift 2
  bash "$GATE" "$@" > "$TMP/out.txt" 2>&1; local got=$?
  if [ "$got" = "$want" ]; then echo "ok    $label (exit $got)"; else echo "FAIL  $label: wanted exit $want, got $got"; head -12 "$TMP/out.txt"; FAILED=1; fi
}

expect 1 "two objects sharing a bare global tag clash on its weak template instantiations" "$TMP/narrow" "$TMP/wide"
expect 0 "an o2_ prefixed tag does not clash with the bare tag; shared std-only instantiations are ignored" "$TMP/prefixed" "$TMP/wide"
expect 0 "the Mach sampling profiler does not clash with an SDK that still uses the bare tags" "$TMP/real" "$TMP/wide"

[ "$FAILED" = 0 ] && echo "test-check-symbol-clash: PASS" || { echo "test-check-symbol-clash: FAIL"; exit 1; }
