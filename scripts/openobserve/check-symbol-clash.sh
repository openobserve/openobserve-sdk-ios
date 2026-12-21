#!/usr/bin/env bash
# Coexistence gate (issue #18148): fails when the build products of two SDKs export the same
# strong symbol. Such a symbol is a "duplicate symbols" error when both are linked statically
# into one app, and an ObjC class in it is a "Class X is implemented in both" warning at runtime.
#
# usage: check-symbol-clash.sh <products-dir-A> <products-dir-B> [--show N]
#   e.g. a Debug-iphonesimulator folder holding only the OpenObserve products and one holding only
#   the other SDK's. Reads every *.framework binary, *.dylib, *.a and *.o below each directory.
#
# Strong definitions clash at link time. Weak C++ definitions are coalesced to ONE copy per process, so
# two SDKs that instantiate a template over a type with the same bare name but another layout (a global
# C `struct stack_trace` held in a std::vector) silently run one SDK's code on the other's data
# (issue #18347). The second pass reports a shared weak C++ symbol unless its demangled name mentions
# only std:: types and builtins. Weak non-C++ symbols (Swift witness tables) are not checked.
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

# Weak, externally defined C++ symbols (hidden ones too: a static link coalesces those as well).
exported_weak() {
  find "$1" \( -name '*.o' -o -name '*.a' -o -name '*.dylib' -o -path '*.framework/*' \) -type f ! -name '*.plist' ! -name '*.h' ! -name '*.modulemap' \
    ! -path '*.dSYM/*' ! -path '*.swiftmodule/*' ! -path '*/Headers/*' ! -path '*/PrivateHeaders/*' ! -path '*/Modules/*' ! -name '*.xcprivacy' ! -path '*/_CodeSignature/*' -print0 |
    while IFS= read -r -d '' f; do
      { nm -gUm "$f" 2>/dev/null || true; } | awk '$0 ~ /weak/ && $0 ~ / external / && $NF ~ /^__Z/ {print $NF}'
    done | sort -u
}

# Reads demangled symbols on stdin and keeps those that name a type other than std:: and builtins.
non_std_symbols() {
  perl -ne '
    chomp; my $s = $_;
    (my $t = $s) =~ s/\[abi:[^\]]*\]|\x27lambda\d*\x27//g;
    $t =~ s/^(?:(?:construction vtable|guard variable|reference temporary #\d+|non-virtual thunk|virtual thunk|covariant return thunk|typeinfo name|typeinfo|vtable|VTT) (?:for|to) )+//;
    my %builtin = map { $_ => 1 } qw(unsigned signed long short int char bool void float double const volatile decltype nullptr
      nullptr_t wchar_t char8_t char16_t char32_t operator new delete noexcept auto struct class enum __int128 true false);
    my $hit = 0;
    while ($t =~ /(?<![\w:~])((?:[A-Za-z_]\w*::)*[A-Za-z_]\w*)/g) {
      my $id = $1;
      next if $id =~ /^std::/ || $builtin{$id} || $id =~ /^(?:__|is_|enable_if$|value$|type$)/;
      $hit = 1; last;
    }
    print "$s\n" if $hit;
  '
}

exported "$A" > "$TMP/a.txt"
exported "$B" > "$TMP/b.txt"
exported_weak "$A" > "$TMP/aw.txt"
exported_weak "$B" > "$TMP/bw.txt"
{ [ -s "$TMP/a.txt" ] || [ -s "$TMP/aw.txt" ]; } && { [ -s "$TMP/b.txt" ] || [ -s "$TMP/bw.txt" ]; } || { echo "no Mach-O symbols found in one of the directories" >&2; exit 2; }

comm -12 "$TMP/a.txt" "$TMP/b.txt" > "$TMP/shared.txt"
echo "symbols: A=$(wc -l < "$TMP/a.txt" | tr -d ' ') B=$(wc -l < "$TMP/b.txt" | tr -d ' ') shared=$(wc -l < "$TMP/shared.txt" | tr -d ' ')"

comm -12 "$TMP/aw.txt" "$TMP/bw.txt" | sed 's/^_//' | c++filt | non_std_symbols > "$TMP/shared_weak.txt"
echo "weak C++ symbols: A=$(wc -l < "$TMP/aw.txt" | tr -d ' ') B=$(wc -l < "$TMP/bw.txt" | tr -d ' ') shared-over-non-std-types=$(wc -l < "$TMP/shared_weak.txt" | tr -d ' ')"

STATUS=0
if [ -s "$TMP/shared.txt" ]; then
  echo "SYMBOL CLASH — both SDKs export these symbols (first $SHOW):"
  head -n "$SHOW" "$TMP/shared.txt"
  STATUS=1
fi
if [ -s "$TMP/shared_weak.txt" ]; then
  echo "WEAK SYMBOL CLASH — both SDKs instantiate the same C++ symbol over a type that is not from std (first $SHOW);"
  echo "the linker keeps ONE copy for the process, so a type with the same name and another layout is corrupted:"
  head -n "$SHOW" "$TMP/shared_weak.txt"
  STATUS=1
fi
[ "$STATUS" = 0 ] || exit 1
echo "symbol-clash gate: PASS (no shared exported symbol, no shared weak symbol over a non-std type)"
