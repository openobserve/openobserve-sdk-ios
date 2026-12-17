# patches/

Applied by `sync-upstream.sh` (with `git apply --3way`) AFTER the rebrand codemod, in
filename order. The codemod reproduces every *string* and *path* rename; these patches
carry only what it cannot express, so a fresh upstream sync reproduces the fork exactly.

Verified: sync from `UPSTREAM_BASE` + rebrand + these patches == the working tree, with
**zero drift** apart from `api-surface-*` and the podspec versions (see "Regenerating" below).

## 0001-remove-datadog-xcworkspace.patch
Deletes `Datadog.xcworkspace` (2 files). A codemod renames; it cannot delete.

Root cause worth understanding before "fixing" this: the workspace is not merely
Datadog-named, it is **broken by the rebrand**. Its `contents.xcworkspacedata` is a
tracked text file, so the content rules rewrite its FileRef to
`group:OpenObserve/OpenObserve.xcodeproj` — but the project directory itself is
skipped by `pathRenames.skip` and stays `OpenObserve/Datadog.xcodeproj`. The result is
a workspace pointing at a path that does not exist, which hijacks
`xcodebuild -scheme` resolution away from `Package.swift`. Deleting it restores the
SPM build that `publish.sh` verifies.

(The `SKIP` regex in rebrand.mjs — `/(^|\/)\.(xcodeproj|xcworkspace)\//` — does NOT
guard these: it needs a literal `.xcodeproj/` after `^` or `/`, but the real
directories are named `Datadog.xcodeproj`, so the guard never fires.)

**The proper long-term fix is Option B, deliberately deferred:** rename both
`Datadog.xcworkspace` -> `OpenObserve.xcworkspace` and `OpenObserve/Datadog.xcodeproj`
-> `OpenObserve/OpenObserve.xcodeproj`. That REPAIRS the dangling FileRef and removes
the last Datadog-named paths from the repo. It is not done here because it repoints
`xcodebuild -scheme` from the verified Package.swift path to the Xcode project path —
a build-system change that must be validated on its own, not smuggled into a release.

## 0002-neutral-ntp-hosts-and-identifiers.patch (regenerated for #18148)
Re-cut against the tree the `O2` ObjC-prefix rules produce: the file names it touches follow the
`^DD` -> `O2` file rename (`DDFormat.swift` -> `O2Format.swift`, ...) and the test/helper
identifiers it mentions use the new names. Its behavioural content is unchanged.

## Coexistence with the upstream SDK in one app (issue #18148)
Everything that is only a RENAME of a shared ObjC/C name lives in `rename-map.json`, not here
(`@objc(DD*)` -> `@objc(O2*)`, `@objc(OT*)` -> `@objc(O2OT*)`, `__dd_private*`, `dd_pprof*`,
`ctor_profiler*`, `dd::profiler`, `processStartTimeIntervalSinceReferenceDate`, the `DD_DEBUG*`
launch arguments, the Kronos `UserDefaults` key). `check-no-datadog.sh` section 5 fails on any
of them, and `check-symbol-clash.sh <dirA> <dirB>` fails when two products dirs export one symbol.
These patches carry only the behaviour a codemod cannot express.

A line ending in `rebrand:keep` is skipped by the codemod; the patches below use it so that
re-running `rebrand.mjs` over a patched tree does not rewrite the literal they add.

## 0003-rum-resource-trace-context-only-when-headers-written.patch
`URLSessionRUMResourcesHandler.modify(request:...)` returned a span context whenever it had
written ANY header. The baggage branch set `hasSetAnyHeader = true`, so with another SDK's
`traceparent` already on the request (headers are never overwritten) only baggage was written
and the RUM resource still claimed its own trace id, which was not on the wire. The patch drops
that assignment: a context is returned only when a trace header was really written. Red-first
test: `testGivenTraceHeadersAlreadySetByAnotherSDK_whenOnlyBaggageIsWritten_itReturnsNoTraceContext`.

## 0004-skip-co-installed-sdk-intake-requests.patch
`NetworkInstrumentationFeature` skipped only requests carrying `O2-API-KEY`, so the intake
uploads of a co-installed SDK were recorded as RUM resources. It now also skips a request that
carries that SDK's auth header (case-insensitive). The vendor literal is the ONE constant
`coInstalledSDKAPIKeyHeaderField` in `NetworkInstrumentationFeature.swift`; `check-no-datadog.sh`
section 6 allow-lists exactly that file and fails if the token appears anywhere else or twice.
Red-first test: `testAutomaticMode_doesNotTrackUploadsOfACoInstalledSDK`.

## 0005-docs-objc-names-and-coexistence.patch
CHANGELOG.md and MIGRATION.md are upstream-owned (not in keep-ours.txt) and would be reset by a
sync, so the ObjC-name migration section and the changelog entry are a patch. `README.md` IS
keep-ours; its "Running beside the Datadog SDK" section is edited in place. The added lines carry
`rebrand:keep` because they spell the old `DD*` names on purpose.

## 0006-widen-opentelemetry-pin.patch
Widens the OpenTelemetry range in `Package.swift` and `OpenObserveTrace.podspec`, which a sync
regenerates from upstream, so it has to be a patch. Upstream pins one minor, and Datadog moves that
minor between its releases, so any single-minor pin makes SPM and CocoaPods fail to resolve the two
SDKs in one app:

| Datadog iOS | `opentelemetry-swift-core` (SPM) | `OpenTelemetry-Swift-Api` (pod) | KSCrash |
|---|---|---|---|
| 3.6.1, 3.11.0 | `.upToNextMinor(from: "2.3.0")` (2.3.x) | `~> 2.3.0` | pods `2.5.0`, SPM resolves 2.6.1 beside us |
| 3.23.0, 3.24.0 | `.upToNextMinor(from: "2.5.0")` (2.5.x) | `~> 2.5.0` | `exact: "2.5.1"`, pods `2.5.1` |

- SPM: `"2.3.0"..<"2.6.0"`. CocoaPods: `'>= 2.3.0', '< 2.6'`. Both intersect Datadog's `2.3.x` and
  `2.5.x` pins, so SPM and CocoaPods resolve to 2.3.x beside Datadog 3.6/3.11 and 2.5.x beside 3.23/3.24.
- Why not the whole 2.x line (`.upToNextMajor(from: "2.3.0")`, `< 3.0`), which was the first choice:
  `opentelemetry-swift-core` 2.6.0 makes `ReadWriteLock` public in `OpenTelemetryApi`, so the unqualified
  `@ReadWriteLock` in `OpenObserveTrace/Sources/OpenTelemetry/OTelSpan.swift` is ambiguous with
  `OpenObserveInternal.ReadWriteLock` and the target fails to compile (found by `pod lib lint`, which
  takes the newest version in range; so would SPM for an app that does not link Datadog). Trace
  sources built unchanged against 2.3.0 and 2.5.1. Raise the cap only after Trace builds on the new
  version, qualifying `ReadWriteLock` as `OpenObserveInternal.ReadWriteLock` (a source patch).
- KSCrash needs no patch: our `from: "2.5.0"` accepts Datadog's `exact: "2.5.1"` (SPM resolved 2.5.1
  beside 3.24.0). `OpenObserveCrashReporting.podspec` pins `KSCrash/* 2.5.0` exactly, so CocoaPods
  cannot take that pod beside Datadog's `2.5.1` crash reporting pod; it is not widened here.
- Re-check this table when Datadog moves its OpenTelemetry minor again.

## Not patched — generated at release time
- `*.podspec` `s.version` is stamped by `publish.sh` (`perl -0pi -e 's/s\.version.../'`) and
  `OpenObserveCore/Sources/Versioning.swift` (`__sdkVersion`) is bumped by hand. Both move in the
  `release:` commit (all 11 podspecs plus Versioning.swift, as for 0.1.0 and 0.2.0), because
  `tools/release/validate-version.sh` fails unless every one equals the tag. Never patch them; the
  fork's committed value is just whatever was last released.
- `api-surface-swift` / `api-surface-objc` are `make api-surface` output. **Run it after every
  sync and commit the result.** These are the only expected content drift besides the podspec
  version — a sync reproduces everything else byte-for-byte.

  They matter more than typical generated files: the surface records public declarations *with
  their default values*, so a behavioural change made in a patch does not appear here until the
  generator re-runs. A freshly synced tree therefore still reads

  ```
  public let OpenObserveNTPServers = ["0.datadog.pool.ntp.org", ...]
  ```

  even though patches/0002 already replaced that list in `ServerOffsetPublisher.swift`. Nothing
  ships it — no podspec globs the repo root — but it is upstream identity sitting in a public
  repo. `check-no-datadog.sh` now scans these two files specifically (they fall outside its
  `*/Sources/*` glob) and fails with a pointer to `make api-surface`.

## Regenerating / adding a patch
Simulate a sync in a throwaway worktree, then diff against `openobserve`:
1. `git worktree add --detach /tmp/sim $(cat scripts/openobserve/UPSTREAM_BASE)`
2. overlay `scripts/openobserve`, restore keep-ours paths, then **copy the tooling in
   AFTER the keep-ours loop** — `keep-ours.txt` lists `scripts/openobserve`, so the
   restore clobbers any newer tooling you staged first (sync-upstream.sh copies from
   `$TOOLING` for exactly this reason);
3. `node scripts/openobserve/rebrand.mjs`;
4. diff vs `openobserve`, capture the delta, verify `git apply --check` + zero drift.
