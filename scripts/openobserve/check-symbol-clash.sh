#!/usr/bin/env bash
# Coexistence gate (issue #18148): fails when the build products of two SDKs export the same
# strong symbol. Such a symbol is a "duplicate symbols" error when both are linked statically
# into one app, and an ObjC class in it is a "Class X is implemented in both" warning at runtime.
#
# usage: check-symbol-clash.sh <products-dir-A> <products-dir-B> [--show N]
#   e.g. a Debug-iphonesimulator folder holding only the OpenObserve products and one holding only
#   the other SDK's. Reads every *.framework binary, *.dylib, *.a and *.o below each directory.
#
# Weak definitions (inline functions, template instantiations, Swift witness tables) are ignored:
# the linker coalesces those, so they never clash.
set -euo pipefail

[ "$#" -ge 2 ] || { echo "usage: $0 <products-dir-A> <products-dir-B> [--show N]" >&2; exit 2; }
A=$1; B=$2; SHOW=40
[ "${3:-}" = "--show" ] && SHOW=${4:-40}
[ -d "$A" ] && [ -d "$B" ] || { echo "both arguments must be directories" >&2; exit 2; }

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

# Strong, externally visible, defined symbols of every Mach-O object below $1.
exported() {
  find "$1" \( -name '*.o' -o -name '*.a' -o -name '*.dylib' -o -path '*.framework/*' \) -type f ! -name '*.plist' ! -name '*.h' ! -name '*.modulemap' \
    ! -path '*.dSYM/*' ! -path '*.swiftmodule/*' ! -path '*/Headers/*' ! -path '*/PrivateHeaders/*' ! -path '*/Modules/*' ! -name '*.xcprivacy' ! -name '_CodeSignature' ! -path '*/_CodeSignature/*' -print0 |
    while IFS= read -r -d '' f; do
      { nm -gUm "$f" 2>/dev/null || true; } | awk '$0 !~ /weak/ && $0 ~ / external / {print $NF}'
    done | sort -u
}

exported "$A" > "$TMP/a.txt"
exported "$B" > "$TMP/b.txt"
[ -s "$TMP/a.txt" ] && [ -s "$TMP/b.txt" ] || { echo "no Mach-O symbols found in one of the directories" >&2; exit 2; }

comm -12 "$TMP/a.txt" "$TMP/b.txt" > "$TMP/shared.txt"
echo "symbols: A=$(wc -l < "$TMP/a.txt" | tr -d ' ') B=$(wc -l < "$TMP/b.txt" | tr -d ' ') shared=$(wc -l < "$TMP/shared.txt" | tr -d ' ')"

if [ -s "$TMP/shared.txt" ]; then
  echo "SYMBOL CLASH — both SDKs export these symbols (first $SHOW):"
  head -n "$SHOW" "$TMP/shared.txt"
  exit 1
fi
echo "symbol-clash gate: PASS (no shared exported symbol)"
