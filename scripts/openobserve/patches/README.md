# patches/

Applied by `sync-upstream.sh` (with `git apply --3way`) AFTER the rebrand codemod, in
filename order. The codemod reproduces every *string* and *path* rename; these patches
carry only what it cannot express, so a fresh upstream sync reproduces the fork exactly.

Verified (simulated in a throwaway worktree for #18148 and again for #18347 with patches 0001-0011, see "Regenerating" below): a sync from
`UPSTREAM_BASE` + keep-ours overlay + rebrand + these patches equals the committed tree except for
exactly these files, which are generated or stamped at release time and not patched:
- `OpenObserveCore/Sources/Versioning.swift` (`__sdkVersion` is `3.11.0` in the simulation, the release version in the tree);
- the `s.version` line of the 11 `*.podspec` files (the 10 pods and `TestUtilities`);
- `api-surface-swift` and `api-surface-objc` (`make api-surface` output; the simulated ones still list the upstream NTP hosts and the pre-patch declaration order).

Anything else that differs is a missing codemod rule or patch.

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

It also carries the deletion of the vendor-proprietary trace propagator (commit `d62f4b303`): the
sources `OpenObserveInternal/Sources/NetworkInstrumentation/OpenObserve/{HTTPHeadersReader,HTTPHeadersWriter,TracingHTTPHeaders}.swift`
and `OpenObserveTrace/Sources/Objc/Tracing/Propagation/HTTPHeadersWriter+objc.swift`, and the tests
`OpenObserveInternal/Tests/NetworkInstrumentation/HTTPHeaders{Reader,Writer}Tests.swift`. A sync does
not resurrect them (checked by the simulation above); a future upstream file of that kind has to be
added to this patch.

## Coexistence with the upstream SDK in one app (issue #18148)
Everything that is only a RENAME of a shared ObjC/C name lives in `rename-map.json`, not here
(`@objc(DD*)` -> `@objc(O2*)`, `@objc(OT*)` -> `@objc(O2OT*)`, `__dd_private*`, `dd_pprof*`,
`ctor_profiler*`, `dd::profiler`, `processStartTimeIntervalSinceReferenceDate`, the `DD_DEBUG*`
launch arguments, the Kronos `UserDefaults` key). `check-no-datadog.sh` section 5 fails on any
of them, and `check-symbol-clash.sh <dirA> <dirB>` fails when two products dirs export one symbol.
These patches carry only the behaviour a codemod cannot express.

The one ObjC class with a bare `@objc` (`OT`, the OpenTracing format-constant holder in `OTTracer+objc.swift`)
is renamed by a file-scoped `^@objc$` rule to `@objc(O2OT)`; its Swift name stays `OT`. Because the closed
list of Profiling C exports lives only in `rename-map.json`, `check-no-datadog.sh` section 5 re-applies the
`COEXISTENCE` rules through `check-coexistence-rules.mjs` and fails if any of them would still change a
line, instead of keeping a second list of symbols. A symbol upstream adds later that no rule names is caught
only by `check-symbol-clash.sh`.

A line ending in `rebrand:keep` is skipped by the codemod; the patches below use it so that
re-running `rebrand.mjs` over a patched tree does not rewrite the literal they add.

## 0003-rum-resource-trace-context-only-when-headers-written.patch
`URLSessionRUMResourcesHandler.modify(request:...)` returned a span context whenever it had
written ANY header. With another SDK's trace headers already on the request (headers are never
overwritten) it still wrote `baggage` or `tracestate`, so the RUM resource claimed its own trace id
although that id was not on the wire. The patch returns the span context only when the header that
carries the trace id was written for one of the injected header types: `traceparent`, `b3` or
`X-B3-TraceId` (`traceIDHeaderFields`). Red-first tests: `testGivenTraceHeadersAlreadySetByAnotherSDK_whenOnlyBaggageIsWritten_itReturnsNoTraceContext`,
`testGivenTraceparentSetByAnotherSDK_whenOnlyTracestateIsWritten_itReturnsNoTraceContext` and
`testGivenB3TraceIDSetByAnotherSDK_whenOnlyOtherB3HeadersAreWritten_itReturnsNoTraceContext`, with
`testGivenOnlyBaggageIsSetByAnotherSDK_whenTraceHeadersAreWritten_itReturnsTheTraceContext` as the positive control.
With several header types, the context is returned if any one of them wrote its trace id header.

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

The five public Swift types of `OpenObserveInternal` that the generic `DD<Name>` rule renames (`DDCrashReport`,
`DDThread`, `DDError`, `DDOptionalExtension`, `DDTag` -> `O2*`) are disclosed there as BREAKING for a custom
`CrashReportingPlugin` (the one product API that mentions `O2CrashReport`, `api-surface-swift`). The rename itself
is kept on purpose; the docs must not claim that Swift code is unaffected.

## 0006-widen-opentelemetry-and-kscrash-ranges.patch
Widens the OpenTelemetry range in `Package.swift` and `OpenObserveTrace.podspec`, and the KSCrash range in
`OpenObserveCrashReporting.podspec`. All three come from upstream and are regenerated by a sync, so it has to
be a patch. Upstream pins one minor, and Datadog moves that minor between its releases, so any single-minor pin
makes SPM and CocoaPods fail to resolve the two SDKs in one app:

| Datadog iOS | `opentelemetry-swift-core` (SPM) | `OpenTelemetry-Swift-Api` (pod) | KSCrash |
|---|---|---|---|
| 3.6.1, 3.11.0, 3.12.0 | `.upToNextMinor(from: "2.3.0")` (2.3.x) | `~> 2.3.0` | pods `2.5.0`; SPM `from: "2.5.0"` (resolves 2.6.1 beside us) |
| 3.13.0 to 3.24.0 | `.upToNextMinor(from: "2.5.0")` (2.5.x) | `~> 2.5.0` | pods `2.5.0` in 3.13.0 and 3.14.0, `2.5.1` from 3.15.0; SPM `from: "2.5.1"` in 3.15.0, `exact: "2.5.1"` in 3.24.0 |

Checked against the upstream `Package.swift`, `DatadogTrace.podspec` and `DatadogCrashReporting.podspec` of tags
3.12.0, 3.13.0, 3.14.0, 3.15.0 and 3.24.0 (the OpenTelemetry pin moved between 3.12.0 and 3.13.0; the KSCrash pod pin between 3.14.0 and 3.15.0).

- SPM: `"2.3.0"..<"2.6.0"`. CocoaPods: `'>= 2.3.0', '< 2.6'`. Both intersect Datadog's `2.3.x` and
  `2.5.x` pins, so SPM and CocoaPods resolve to 2.3.x beside Datadog 3.12 and earlier and 2.5.x beside 3.13 and later.
- Why not the whole 2.x line (`.upToNextMajor(from: "2.3.0")`, `< 3.0`), which was the first choice:
  `opentelemetry-swift-core` 2.6.0 makes `ReadWriteLock` public in `OpenTelemetryApi`, so the unqualified
  `@ReadWriteLock` in `OpenObserveTrace/Sources/OpenTelemetry/OTelSpan.swift` is ambiguous with
  `OpenObserveInternal.ReadWriteLock` and the target fails to compile (found by `pod lib lint`, which
  takes the newest version in range; so would SPM for an app that does not link Datadog). Trace
  sources built unchanged against 2.3.0 and 2.5.1. Raise the cap only after Trace builds on the new
  version, qualifying `ReadWriteLock` as `OpenObserveInternal.ReadWriteLock` (a source patch).
- KSCrash, SPM: needs no patch, our `from: "2.5.0"` accepts Datadog's `exact: "2.5.1"` (SPM resolved 2.5.1 beside 3.24.0).
- KSCrash, CocoaPods: the `KSCrash/Recording` and `KSCrash/Filters` pins of `OpenObserveCrashReporting.podspec` are
  `'~> 2.5.0'` (2.5.x). Upstream pins `2.5.0` exactly, which cannot resolve beside `DatadogCrashReporting` from 3.15.0 on
  (`2.5.1` exactly): `pod install` failed with "could not find compatible versions for pod KSCrash/Recording" before the
  change and resolves KSCrash 2.5.1 after it (tested with `DatadogCrashReporting` 3.20.0, the newest on trunk at the time).
  `pod lib lint OpenObserveCrashReporting.podspec --platforms=ios --include-podspecs=OpenObserveInternal.podspec --allow-warnings` passes.
  Only 2.5.0 and 2.5.1 exist in the 2.5 line, and 2.5.1 has compile-level evidence only (that lint plus the SPM build); 2.6.x is excluded on purpose.
- Re-check this table when Datadog moves its OpenTelemetry minor or its KSCrash pin again.

## 0007-keep-session-replay-layer-swizzle-installed.patch
`ScreenChangeMonitor.stop()` restored the `CALayer` implementations it had captured, and `ScreenChangeScheduler.stop()`
dropped the monitor, so stopping Session Replay (or a session left out by the replay sample rate) discarded a wrapper another
SDK had installed above ours. The monitor now swizzles once, `stop()` only stops the aggregator (which ignores layer callbacks
while stopped), and the unswizzle moves to `deinit`; the scheduler keeps its monitor between `stop()` and `start()`.
Red-first tests: `ScreenChangeMonitorTests.testStop_keepsTheWrapperAnotherSDKInstalledOnTheSameMethod` and
`ScreenChangeSchedulerTests.testStop_keepsTheWrapperAnotherSDKInstalledOnTheSameMethod`, which install the other wrapper with raw
runtime calls (`ForeignDisplayWrapper`), since a second `MethodSwizzler` shares our registry and would hide the bug.

## 0008-session-replay-o2-extension-point.patch
`UIView: OpenObserveExtended` published `view.dd` from this SDK, which is ambiguous with the other SDK's `dd` on `UIView`.
`UIView` now conforms to the new `O2Extended` (`view.o2`, `Class.o2`; `view.o2.sessionReplayPrivacyOverrides` replaces
`view.dd.sessionReplayPrivacyOverrides`), and the `dd` defaults of `OpenObserveExtended` are `@_disfavoredOverload`, which makes
`x.dd` resolve to the other SDK's on class types; value types stay ambiguous (see README). The patch also carries the build-only
two-module check `SmokeTests/coexist-compile`, which fails with `ambiguous use of 'dd'` before the change. Red-first tests:
`SessionReplayPrivacyOverridesTests.testUIViewDoesNotPublishTheDDExtensionPoint` and the `o2` call sites (including `SmokeTests/spm`); the MIGRATION entry is
in patch 0011.

## 0009-trace-headers-of-one-type-written-together.patch
Two tracers on one request: the RUM handler merged `baggage` with the new `session.id` winning, and the Trace handler wrote each
header on its own, so one SDK's `traceparent` could carry the other SDK's session id. Both handlers now skip a header type whose
trace id header (`traceparent`, `b3`, `X-B3-TraceId`) is already on the request, so its `tracestate`, `baggage` and sibling B3
headers are left alone, and the Trace handler returns a trace context only when a trace id header was written (as 0003 did for RUM).
Red-first tests in `URLSessionRUMResourcesHandlerTests` (`testGivenTraceparentAndBaggageSetByAnotherSDK_itKeepsTheOtherSDKsSessionID`,
`testGivenTwoSessionsModifyTheSameRequest_traceparentAndSessionIDComeFromTheFirstOne`; the three 0003 tests and
`...itDoesNotOverwriteTraceHeadersAndBaggage` change their expectation) and `TracingURLSessionHandlerTests`.

## 0010-skip-client-token-requests.patch
The Flags assignment request authenticates with `o2-client-token`, not `O2-API-KEY`, so the network layer recorded it as a RUM
resource, and the other SDK's Flags request (`dd-client-token`) too. `NetworkInstrumentationFeature` now also skips those two headers
(the second vendor literal is the constant `coInstalledSDKClientTokenHeaderField`; `check-no-datadog.sh` section 6 allows each of the
two constants once, in that file) and `FlagAssignmentsRequest` uses the new `URLRequestBuilder.HTTPHeader.o2ClientTokenHeaderField`.
Red-first tests: `testAutomaticMode_doesNotTrackFlagAssignmentRequests` and `testAutomaticMode_doesNotTrackFlagRequestsOfACoInstalledSDK`.
No URLProtocol marker is added: every internal request already carries one of the two headers, and a marker is lost when the other
SDK rebuilds the request in its own `resume` hook.

## 0011-docs-0.2.1-changelog-and-migration.patch
The 0.2.1 CHANGELOG entry and the MIGRATION sections for `view.o2` and the git-tag CocoaPods install. Applies after 0005, which
creates the 0.2.0 entry it sits above. `README.md` is keep-ours and edited in place.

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

## Checks that need a build, run by hand after each sync
`sync-upstream.sh` runs `make api-surface`, `check-no-datadog.sh` and `check-attribution.mjs`, and fails on red.
`check-symbol-clash.sh <dirA> <dirB>` is NOT run by the sync, nor by CI: it needs built products. After each sync, build a
consumer package that links all products of the fork and of the LATEST Datadog release (`exact:` version), collect
the per-target `.o` files of each SDK into two folders and run it on them. It must report 0 shared symbols and 0 shared weak symbols over a non-std type (`scripts/openobserve/test-check-symbol-clash.sh` is its self-test). It is the only
net for an exported C/C++ symbol that upstream adds later and no codemod rule names.

## Regenerating / adding a patch
Simulate a sync in a throwaway worktree, then diff against `openobserve`:
1. `git worktree add --detach /tmp/sim $(cat scripts/openobserve/UPSTREAM_BASE)`
2. overlay `scripts/openobserve`, restore keep-ours paths, then **copy the tooling in
   AFTER the keep-ours loop** — `keep-ours.txt` lists `scripts/openobserve`, so the
   restore clobbers any newer tooling you staged first (sync-upstream.sh copies from
   `$TOOLING` for exactly this reason);
3. `node scripts/openobserve/rebrand.mjs`;
4. `git add -A` (`git apply --3way` refuses a file whose working copy differs from the index, and the rebrand does not stage its rewrites), apply the patches in order, diff vs `openobserve`, capture the delta, verify `git apply --check`. The only differences left must be the ones listed at the top of this file.
5. `git worktree remove` the simulation.
