#!/usr/bin/env bash
# Zero-Datadog gate (doc 08 §5) for the iOS fork. Fails if anything that SHIPS in a
# published pod carries a Datadog identity — in its CONTENT or in its PATH.
# Excludes rebrand tooling, .build, and Apache-2.0 §4 per-file attribution headers
# (retained deliberately; verified by check-attribution.mjs).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# Every podspec globs "<Pod>/Sources/**/*.swift", so the shipped set is */Sources/*.
# NOTE: this deliberately matches ANY */Sources — the previous glob was
# 'OpenObserve*/Sources/*', which silently skipped TestUtilities/Sources even though
# TestUtilities.podspec is published. A gate that misses a published pod is worse than
# no gate: it reports PASS.
PATHS=$(git ls-files '*/Sources/*' 'Sources/*' 2>/dev/null || true)
[ -n "$PATHS" ] || { echo "no shipped sources?"; exit 1; }

FAIL=0

# --- 1. PATHS -----------------------------------------------------------------
# CocoaPods ships the directory structure, so a dir named Datadog/ lands inside the
# published artifact even when every file's content is clean. This is exactly how
# OpenObserveInternal/Sources/NetworkInstrumentation/Datadog and
# TestUtilities/Sources/Mocks/Datadog* passed a content-only gate.
PATH_HITS=$(echo "$PATHS" | grep -iE '(^|/)datadog' || true)
if [ -n "$PATH_HITS" ]; then
  echo "ZERO-DATADOG GATE FAILED — Datadog-named PATH inside a published pod:"
  echo "$PATH_HITS" | head -40
  echo "total: $(echo "$PATH_HITS" | wc -l | tr -d ' ')"
  FAIL=1
fi

# --- 2. CONTENT ---------------------------------------------------------------
# NOTE: `datadog\.` (bare lowercase + dot) catches HOSTNAMES like the upstream NTP vendor zone
# `[0-3].datadog.pool.ntp.org`, which every other pattern here misses — they all require an
# uppercase letter or the `hq` suffix. That gap shipped a default-on DNS lookup naming the
# upstream vendor in the published Android alpha1. Do not remove it.
HITS=$(echo "$PATHS" | xargs grep -nE \
  '\bDatadog[A-Za-z]|\bDATADOG|datad0g|ddog-gov|\bddtags\b|\bddsource\b|DD-API-KEY|com\.datadoghq|\bdd=s:|\bdd=p:|datadog\.pool|datadog\.[a-z]+\.(org|com|net)' \
  2>/dev/null | grep -viE 'developed at Datadog|Copyright .*Datadog|licensed under' || true)
if [ -n "$HITS" ]; then
  echo "ZERO-DATADOG GATE FAILED — Datadog token in shipped source CONTENT:"
  echo "$HITS" | head -40
  echo "total: $(echo "$HITS" | wc -l | tr -d ' ')"
  FAIL=1
fi

# --- 3. GENERATED API SURFACE -------------------------------------------------
# api-surface-swift / api-surface-objc are `make api-surface` output committed at the REPO ROOT,
# so they fall outside the */Sources/* glob above. They are a snapshot of public declarations
# INCLUDING their default values, which means a behavioural fix in a patch does not update them —
# only re-running the generator does.
#
# Concretely: patches/0002 replaces the upstream NTP vendor pool with neutral providers in
# ServerOffsetPublisher.swift, but a freshly synced tree still carries the OLD list here:
#   public let OpenObserveNTPServers = ["0.datadog.pool.ntp.org", ...]
# Nothing ships it (no podspec globs the repo root), but it is upstream identity sitting in a
# public repo, and every pattern in section 2 would have caught it had the file been in scope.
# Regenerate after each sync — `make api-surface` — rather than hand-editing.
SURFACE=$(git ls-files 'api-surface-*' 2>/dev/null || true)
if [ -n "$SURFACE" ]; then
  SURF_HITS=$(echo "$SURFACE" | xargs grep -nE \
    '\bDatadog[A-Za-z]|\bDATADOG|datad0g|ddog-gov|com\.datadoghq|datadog\.pool|datadog\.[a-z]+\.(org|com|net)' \
    2>/dev/null | grep -viE 'developed at Datadog|Copyright .*Datadog|licensed under' || true)
  if [ -n "$SURF_HITS" ]; then
    echo "ZERO-DATADOG GATE FAILED — upstream identity in the generated API surface:"
    echo "$SURF_HITS" | head -10
    echo "  Regenerate it: make api-surface   (it is generator output, do not hand-edit)"
    FAIL=1
  fi
fi

# --- 4. PUBLISHED METADATA: no fabricated human identities --------------------
# The podspecs are what CocoaPods publishes. Upstream lists four named Datadog engineers as
# `s.authors`; the datadoghq.com -> openobserve.ai rule rewrote their EMAIL ADDRESSES, inventing
# contact details for real people who do not work here — inaccurate personal data and an implied
# endorsement. It shipped in 0.1.0-alpha.1 before anyone noticed, because the gate only ever read
# source, never the metadata we actually publish.
#
# `authors` is package-MAINTAINER metadata: it must name OpenObserve. Apache-2.0 attribution is a
# separate mechanism and is NOT touched here — it lives in the per-file headers, the Copyright
# lines, NOTICE and LICENSE, and is verified by check-attribution.mjs.
IDENT_HITS=$(grep -nE '"[^"]+"\s*=>\s*"[^"@]+@(datadoghq\.com|openobserve\.ai)"' ./*.podspec 2>/dev/null \
  | grep -viE '"OpenObserve"\s*=>\s*"info@openobserve\.ai"' || true)
if [ -n "$IDENT_HITS" ]; then
  echo "ZERO-DATADOG GATE FAILED — individual identity in published podspec metadata:"
  echo "$IDENT_HITS" | head -20
  echo "  s.authors must be the maintaining ORG: { \"OpenObserve\" => \"info@openobserve.ai\" }"
  echo "  Never an upstream engineer's name — neither with their real address (false endorsement)"
  echo "  nor rewritten to @openobserve.ai (fabricated personal data)."
  FAIL=1
fi

# --- 5. RUNTIME / LINKER NAMESPACE: coexist with the upstream SDK in one process --------------
# Both SDKs can be installed in the SAME app (issue #18148). That only links and runs if no
# ObjC runtime name and no exported C symbol is shared with the upstream SDK, so every such name
# must carry the O2 prefix. A shared `@objc(DDRUM)` or `__dd_private_*` fails the static link
# with "duplicate symbols" and logs "Class ... is implemented in both" at runtime.
#
# Scope: all shipped sources, including the ObjC/C/C++ targets that sit outside */Sources/*
# (OpenObserveCore/Private, OpenObserveProfiling/Mach), the rum-models-generator that prints the
# ObjC names of the generated models (a bare "DD" prefix literal), plus the generated ObjC surface.
# `make api-surface` regenerates api-surface-objc; rename-map.json owns the rewrite, never hand-edit.
# The Profiling C exports are checked by re-applying the COEXISTENCE rules (check-coexistence-rules.mjs),
# so the closed list lives only in rename-map.json; lowercase `dd_` / `dd::` in the C/C++ targets is flagged
# whatever its name. Symbols upstream adds later are caught by check-symbol-clash.sh, which needs builds.
NATIVE=$(git ls-files 'OpenObserveCore/Private/*' 'OpenObserveProfiling/Mach/*' 2>/dev/null || true)
GENERATOR=$(git ls-files 'tools/rum-models-generator/Sources/*' 2>/dev/null || true)
NS_SCOPE=$(printf '%s\n%s\n%s\n%s\n' "$PATHS" "$NATIVE" "$GENERATOR" "$(git ls-files 'api-surface-objc' 2>/dev/null || true)" | sed '/^$/d')
NS_HITS=$(echo "$NS_SCOPE" | xargs grep -nE \
  '@objc\(DD|@objc\(OT[A-Z]|"DD"|(^|[^A-Za-z0-9_-])DD[A-Z]|__dd_private|\bdd_pprof|(^|[^A-Za-z0-9_])processStartTimeIntervalSinceReferenceDate|(^|[^A-Za-z0-9_])ctor_profiler_|\bdd::profiler' \
  2>/dev/null | grep -viE 'developed at Datadog|Copyright .*Datadog|licensed under|DD[A-Za-z]*\.java' || true)
# Any lowercase `dd_` / `dd::` identifier in the C/C++ targets would be an exported symbol shared with the upstream SDK.
NATIVE_HITS=$(echo "$NATIVE" | sed '/^$/d' | xargs grep -nE '(^|[^A-Za-z0-9_])dd_[a-z]|(^|[^A-Za-z0-9_])dd::|_dd_[a-z]' 2>/dev/null || true)
NS_HITS=$(printf '%s\n%s\n' "$NS_HITS" "$NATIVE_HITS" | sed '/^$/d' || true)
# The Profiling C exports and the OpenTracing `OT` holder are owned by the COEXISTENCE rules in
# rename-map.json. Re-apply those rules instead of keeping a second list here: any line that would
# still change is an identifier the rules own that is un-prefixed.
RULE_HITS=$(echo "$NS_SCOPE" | xargs node scripts/openobserve/check-coexistence-rules.mjs 2>&1 | grep -v '^total:' || true)
NS_HITS=$(printf '%s\n%s\n' "$NS_HITS" "$RULE_HITS" | sed '/^$/d' || true)
if [ -n "$NS_HITS" ]; then
  echo "ZERO-DATADOG GATE FAILED — shared ObjC/C namespace with the upstream SDK (breaks coexistence):"
  echo "$NS_HITS" | head -40
  echo "total: $(echo "$NS_HITS" | wc -l | tr -d ' ')"
  echo "  Fix it with a rule in rename-map.json, then: node scripts/openobserve/rebrand.mjs && make api-surface"
  FAIL=1
fi

# --- 6. THE UPSTREAM AUTH HEADERS: exactly one allowed mention of each ---------------------
# To keep a co-installed SDK's own requests (intake uploads, Flags assignments) out of RUM resources
# (issues #18148, #18347) the network layer must recognise that SDK's auth headers, so ONE constant
# per header in ONE file names them. Everything else must stay clean, and the allowed file may hold
# each of them only once.
KEY_ALLOWED='OpenObserveInternal/Sources/NetworkInstrumentation/NetworkInstrumentationFeature.swift'
KEY_HITS=$(echo "$PATHS" | xargs grep -inE 'dd-api-key|dd-client-token' 2>/dev/null || true)
KEY_BAD=$(echo "$KEY_HITS" | grep -v "^$KEY_ALLOWED:" | sed '/^$/d' || true)
KEY_API_IN_ALLOWED=$(echo "$KEY_HITS" | grep "^$KEY_ALLOWED:" | grep -ic 'dd-api-key' || true)
KEY_TOKEN_IN_ALLOWED=$(echo "$KEY_HITS" | grep "^$KEY_ALLOWED:" | grep -ic 'dd-client-token' || true)
if [ -n "$KEY_BAD" ] || [ "$KEY_API_IN_ALLOWED" -gt 1 ] || [ "$KEY_TOKEN_IN_ALLOWED" -gt 1 ]; then
  echo "ZERO-DATADOG GATE FAILED — each upstream auth header may appear only once, in $KEY_ALLOWED:"
  echo "$KEY_HITS" | head -10
  FAIL=1
fi

[ "$FAIL" = "0" ] || exit 1
echo "zero-Datadog gate: PASS (shipped pod sources + published metadata clean)"
