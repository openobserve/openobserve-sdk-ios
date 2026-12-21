> **OpenObserve fork.** This project is a fork of the corresponding Datadog SDK,
> distributed under the Apache License 2.0 and modified by OpenObserve, Inc.
> See [`NOTICE`](./NOTICE) for attribution and [`LICENSE`](./LICENSE) for terms.
<p>
    <a href="https://swiftpackageindex.com/DataDog/dd-sdk-ios">
        <img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FDataDog%2Fdd-sdk-ios%2Fbadge%3Ftype%3Dplatforms" />
    </a>
    <a href="https://swiftpackageindex.com/DataDog/dd-sdk-ios">
        <img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FDataDog%2Fdd-sdk-ios%2Fbadge%3Ftype%3Dswift-versions" />
    </a>
    <a href="https://swiftpackageindex.com/DataDog/dd-sdk-ios">
        <img src="https://img.shields.io/github/v/release/DataDog/dd-sdk-ios?style=flat&label=Swift%20Package%20Index&color=red" />
    </a>
    <a href="https://cocoapods.org/pods/DatadogCore">
        <img src="https://img.shields.io/github/v/release/DataDog/dd-sdk-ios?style=flat&label=CocoaPods" />
    </a>
</p>


# Datadog SDK for iOS and tvOS

> Swift and Objective-C libraries to interact with Datadog on iOS and tvOS.

## Getting Started

### Log Collection

See the dedicated [Datadog iOS Log Collection][1] documentation to learn how to send logs from your iOS application to Datadog.

![Datadog iOS Log Collection](docs/images/logging.png)

### Trace Collection

See [Datadog iOS Trace Collection][2] documentation to try it out.

![Datadog iOS Log Collection](docs/images/tracing.png)

### RUM Events Collection

See [Datadog iOS RUM Collection][3] documentation to try it out.

![Datadog iOS RUM Collection](docs/images/rum.png)

#### WebView Tracking

RUM allows you to monitor web views and eliminate blind spots in your hybrid mobile applications. See [WebView Tracking][5] documentation to try it out.

Web view tracking needs `@openobserve/browser-rum` `0.4.4` or later on the page. Earlier versions of the browser SDK do not find the bridge this SDK injects into the web view, so the page reports its own separate session.

## Integrations

If you use [Alamofire][7], [Apollo GraphQL][8], [SDWebImage][9], or [OpenAPI Generator][10], see [Integrated Libraries][4] to learn how to instrument requests automatically.

## Running beside the Datadog SDK

The OpenObserve SDK can be linked and run in the same app as the official Datadog SDK, for example to compare the two side by side while you migrate. Linked statically or dynamically through Swift Package Manager, the two SDKs build with no duplicate symbols and no `Class ... is implemented in both` warnings.

**Install**

Swift Package Manager is the supported way to install this SDK. CocoaPods Trunk is read-only, so no `0.2.x` pod is published there.

```swift
.package(url: "https://github.com/openobserve/openobserve-sdk-ios", from: "0.2.1")
```

Add the products you use (`OpenObserveCore`, `OpenObserveRUM`, `OpenObserveLogs`, `OpenObserveTrace`, `OpenObserveSessionReplay`, `OpenObserveCrashReporting`, `OpenObserveWebViewTracking`, `OpenObserveFlags`, `OpenObserveProfiling`) to your target.

With CocoaPods, install from the git tag. Every pod pins `OpenObserveInternal` to its own version, so list `OpenObserveInternal` and `OpenObserveCore` and every module you use, each with the same tag. Listing only `OpenObserveRUM` fails to resolve:

```ruby
openobserve = { :git => 'https://github.com/openobserve/openobserve-sdk-ios.git', :tag => '0.2.1' }

pod 'OpenObserveInternal', openobserve
pod 'OpenObserveCore', openobserve
pod 'OpenObserveRUM', openobserve
# add the others you use, each with `openobserve`:
# pod 'OpenObserveLogs', openobserve
# pod 'OpenObserveTrace', openobserve              # also resolves OpenTelemetry-Swift-Api from Trunk
# pod 'OpenObserveSessionReplay', openobserve
# pod 'OpenObserveCrashReporting', openobserve     # also resolves KSCrash 2.5.x from Trunk
# pod 'OpenObserveWebViewTracking', openobserve
# pod 'OpenObserveFlags', openobserve
# pod 'OpenObserveProfiling', openobserve
```

**Verified versions** (2026-12-17, iOS Simulator; no other version or platform was tested)

- Swift Package Manager resolved this SDK beside Datadog iOS `3.6.1`, `3.11.0` and `3.24.0`. The OpenTelemetry package range is `2.3.0` up to, but not including, `2.6.0`, so it resolved to `2.3.0` beside `3.6.1` and `3.11.0` and to `2.5.1` beside `3.24.0`. `KSCrash` resolved to `2.5.1` beside `3.24.0`.
- A sample app that links both SDKs built for the iOS Simulator (arm64) and started with Datadog iOS `3.24.0` and this SDK.
- `scripts/openobserve/check-symbol-clash.sh` on the objects built for the iOS Simulator from a package that links the 9 products of this SDK and the 9 products of Datadog iOS `3.24.0` reported no shared exported symbol and no shared Objective-C class. That run ignored weak symbols, so it did not see the Profiling crash described next.
- The C struct tags and typedefs of `OpenObserveProfiling` (`o2_stack_trace`, `o2_stack_frame`, `o2_binary_image`, `o2_sampling_config`, `o2_stack_trace_callback_t`) carry an `o2_` prefix. They were global names, so a `std::vector<stack_trace>` instantiation was shared with `DatadogProfiling` from Datadog iOS `3.18.0` on, which lays the struct out differently, and the profiler could crash while flushing samples with both Profiling products linked. `check-symbol-clash.sh` now also compares weak C++ symbols. On objects built for the iOS Simulator from the Mach sources of this SDK and of Datadog iOS `3.24.0` it reported 70 shared weak symbols over `stack_trace` before the rename and none after it. No app that starts both profilers was run.
- CocoaPods: `pod lib lint OpenObserveCrashReporting.podspec --platforms=ios` passed (`KSCrash` `~> 2.5.0`), and `pod install` resolved `OpenObserveCrashReporting` together with `DatadogCrashReporting` `3.20.0`, the newest Datadog version on the CocoaPods trunk at that time, to `KSCrash` `2.5.1`. The other pods were not linted for this release and no CocoaPods app was built or run.

**Known limitation**

- Datadog iOS `2.x` cannot be resolved through Swift Package Manager beside this SDK. Both declare an `OpenTelemetryApi` target, and `2.x` ships its own OpenTelemetry mirror. Use Datadog iOS `3.x`.
- `OpenObserveCrashReporting` accepts `KSCrash` `2.5.x`. The `DatadogCrashReporting` pod pins `KSCrash` `2.5.1` exactly from Datadog iOS `3.15.0` on (`3.14.0` and earlier pin `2.5.0`), so a CocoaPods app that links both crash reporting pods resolves to `2.5.1`. This SDK was only built against `KSCrash` `2.5.1` through that lint; its crash reporting was not exercised at runtime beside Datadog.

**What is isolated**

- Every Objective-C runtime name and exported C symbol carries an `O2` prefix (`O2RUM`, `O2Configuration`, `O2OT`, `__o2_private_*`, `o2_pprof_*`), so nothing is shared with the Datadog SDK's `DD*` and `OT` names. See [MIGRATION.md](MIGRATION.md).
- Launch arguments and the debug environment override use their own names (`O2_DEBUG`, `O2_DEBUG_RUM`, `O2_SESSION_TYPE`), and the cached NTP offset has its own `UserDefaults` key.
- This SDK ignores the other SDK's intake uploads and Flags requests (and its own Flags requests), so they do not show up as RUM resources, and a resource carries a trace context only when the header that carries its trace id (`traceparent`, `b3` or `X-B3-TraceId`) was written to the request.

**What is not isolated**

- **Trace header ordering.** Both SDKs add headers to the same request; the SDK installed last runs first and wins. This SDK treats the headers of one header type as a unit: when the trace id header of that type (`traceparent`, `b3` or `X-B3-TraceId`) is already on the request, it writes none of that type's headers, so it never adds its `session.id` to `baggage` beside another SDK's trace id. The other SDK may still overwrite `session.id` in `baggage` when it runs second, and nothing here can stop that. Give each SDK a different header type, for example Datadog on `.datadog` and OpenObserve on `.tracecontext`.
- **Crash reporting.** Only one crash reporter can run per process. Enable `CrashReporting` in one SDK only.
- **Swizzling.** Both SDKs swizzle `URLSession` and, for Session Replay, `CALayer`. Each SDK restores the implementation it captured when it stops, which discards a wrapper the other SDK installed above it. Keep both SDKs running for the life of the process.
  - Stopping or sampling out Session Replay in this SDK (`SessionReplay.stopRecording()`, or a session that the replay sample rate leaves out) no longer touches the `CALayer` swizzle: it stays installed and only observation stops. It is removed when the Session Replay feature is deallocated.
  - Not fixable here: when the other SDK stops its own Session Replay, it can restore the implementation it captured and drop this SDK's wrapper, so Session Replay in this SDK stops seeing screen changes until it is restarted. Deallocating this SDK's Session Replay feature does the same to the other SDK when this SDK was started first.
- **The Datadog SDK records this SDK's uploads and Flags requests.** It skips only requests that carry its own `DD-API-KEY` or `DD-CLIENT-TOKEN` header, so the uploads of this SDK (`O2-API-KEY`) and its Flags assignment requests (`o2-client-token`, sent to `*.ff-cdn.openobserve.ai`) show up as RUM resources in Datadog. Drop them with a resource event mapper on the Datadog side:

  ```swift
  var rum = RUM.Configuration(applicationID: "<datadog application id>")
  rum.resourceEventMapper = { $0.resource.url.hasPrefix("https://<your-openobserve-host>") ? nil : $0 }
  RUM.enable(with: rum)
  ```

- **The intake skip matches by header name only.** This SDK does not track a request that carries an `O2-API-KEY`, `o2-client-token`, `dd-api-key` or `dd-client-token` header, whatever its value or destination, so an app's own request that carries one of them is not recorded as a RUM resource either.
- **The `dd` extension point.** Both SDKs publish `dd` on common types through a protocol extension. This SDK no longer publishes it on `UIView`: the Session Replay privacy overrides are `view.o2.sessionReplayPrivacyOverrides` (it was `view.dd.sessionReplayPrivacyOverrides` in `0.2.0`), so `view.dd` is the other SDK's alone. On the class types `JSONEncoder`, `Thread`, `UIApplication`, `URLSessionTask`, `Bundle`, `UIImage`, `UIColor` and `SwiftUI.Path`, this SDK's `dd` is disfavored, so `x.dd` resolves to the other SDK's. `x.dd` is still ambiguous, and does not compile, on the value types `Array`, `Dictionary`, `Double`, `UUID`, `CGSize`, `CGPoint`, `CGFloat` and `CGRect` in a module that links both SDKs; the compile check is `SmokeTests/coexist-compile`.
- **SwiftUI view modifiers.** `trackRUMView` and the other SwiftUI modifiers default to the main SDK instance, so they report to whichever SDK was initialized as the default one.
- **SwiftUI `trackRUMView` is ambiguous.** Both SDKs declare `View.trackRUMView(name:attributes:in:)` with the same signature, and extension members are visible in every file of a module that links both SDKs. A call without `in:` does not compile, even in a file that imports one SDK. Pass the core explicitly. In a file that imports only this SDK, `trackRUMView(name: "Cart", in: CoreRegistry.default)` is enough. In a file that imports both SDKs, an unqualified `CoreRegistry` is ambiguous too, so qualify it: `trackRUMView(name: "Cart", in: OpenObserveCore.CoreRegistry.default)` (and `DatadogCore.CoreRegistry.default` for the Datadog modifier). Keeping each SDK's view modifiers in files that import only that SDK avoids the qualification.

## Contributing

Pull requests are welcome. First, open an issue to discuss what you would like to change. For more information, read the [Contributing Guide](CONTRIBUTING.md).

## License

[Apache License, v2.0](LICENSE)

## Supported Versions

See the [Supported Versions][6] documentation for more details.

[1]: https://docs.datadoghq.com/logs/log_collection/ios
[2]: https://docs.datadoghq.com/tracing/setup_overview/setup/ios
[3]: https://docs.datadoghq.com/real_user_monitoring/ios
[4]: https://docs.datadoghq.com/real_user_monitoring/mobile_and_tv_monitoring/integrated_libraries/ios
[5]: https://docs.datadoghq.com/real_user_monitoring/mobile_and_tv_monitoring/web_view_tracking?tab=ios
[6]: https://docs.datadoghq.com/real_user_monitoring/mobile_and_tv_monitoring/supported_versions/ios/
[7]: https://github.com/Alamofire/Alamofire
[8]: https://github.com/apollographql/apollo-ios
[9]: https://github.com/SDWebImage/SDWebImage
[10]: https://github.com/OpenAPITools/openapi-generator
