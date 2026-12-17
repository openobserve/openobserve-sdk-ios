/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

import Foundation
import OpenObserveInternal

#if !os(watchOS)

// swiftlint:disable duplicate_imports
#if swift(>=6.0)
internal import OpenObserveMachProfiler
#else
@_implementationOnly import OpenObserveMachProfiler
#endif
// swiftlint:enable duplicate_imports

internal final class AppLaunchProfiler: FeatureMessageReceiver {
    /// Shared counter to track pending `AppLaunchProfiler`s from handling the `ProfilerStop` message
    private static var pendingInstances: Int = 0
    private static let lock = NSLock()

    private let telemetryController: ProfilingTelemetryController

    init(telemetryController: ProfilingTelemetryController = .init()) {
        Self.registerInstance()
        self.telemetryController = telemetryController
    }

    func receive(message: FeatureMessage, from core: OpenObserveCoreProtocol) -> Bool {
        guard case let .payload(cmd as ProfilerStop) = message else {
            return false
        }

        let profileStatus = o2_ctor_profiler_get_status()
        guard profileStatus == CTOR_PROFILER_STATUS_RUNNING
                || profileStatus == CTOR_PROFILER_STATUS_TIMEOUT
                || profileStatus == CTOR_PROFILER_STATUS_STOPPED else {
            if profileStatus != CTOR_PROFILER_STATUS_SAMPLED_OUT
                && profileStatus != CTOR_PROFILER_STATUS_PREWARMED {
                telemetryController.send(metric: AppLaunchMetric.statusNotHandled)
            }
            return false
        }

        o2_ctor_profiler_stop()
        core.set(context: ProfilingContext(status: .current))
        defer { Self.unregisterInstance() }

        guard let profile = o2_ctor_profiler_get_profile() else {
            telemetryController.send(metric: AppLaunchMetric.noProfile)
            return false
        }

        var data: UnsafeMutablePointer<UInt8>?
        let start = o2_pprof_get_start_timestamp_s(profile)
        let end = o2_pprof_get_end_timestamp_s(profile)
        let duration = (end - start).dd.toInt64Nanoseconds
        let size = o2_pprof_serialize(profile, &data)

        guard let data else {
            telemetryController.send(metric: AppLaunchMetric.noData)
            return false
        }

        let pprof = Data(bytes: data, count: size)
        o2_pprof_free_serialized_data(data)

        core.scope(for: ProfilerFeature.self).eventWriteContext { context, writer in
            let event = ProfileEvent(
                family: "ios",
                runtime: "ios",
                version: "4",
                start: Date(timeIntervalSince1970: start),
                end: Date(timeIntervalSince1970: end),
                attachments: [ProfileEvent.Constants.wallFilename],
                tags: [
                    "\(O2Tag.service):\(context.service)",
                    "\(O2Tag.version):\(context.version)",
                    "\(O2Tag.sdkVersion):\(context.sdkVersion)",
                    "profiler_version:\(context.sdkVersion)",
                    "runtime_version:\(context.os.version)",
                    "\(O2Tag.env):\(context.env)",
                    "source:\(context.source)",
                    "language:swift",
                    "format:pprof",
                    "remote_symbols:yes",
                    "operation:launch"
                ].joined(separator: ","),
                additionalAttributes: cmd.context
            )

            writer.write(value: pprof, metadata: event)
            self.telemetryController.send(metric: AppLaunchMetric(status: .init(profileStatus), durationNs: duration, fileSize: Int64(size)))
        }

        return true
    }
}

// MARK: - Handle AppLaunchProfiler instances

private extension AppLaunchProfiler {
    /// Registers the `AppLaunchProfiler` to handle the `ProfilerStop` message.
    static func registerInstance() {
        lock.lock()
        defer { lock.unlock() }

        pendingInstances += 1
    }

    /// Decrements the pending instance counter and destroys the profiler when all instances are done.
    static func unregisterInstance() {
        lock.lock()
        defer { lock.unlock() }

        pendingInstances -= 1
        if pendingInstances <= 0 {
            o2_ctor_profiler_destroy()
        }
    }
}

// MARK: - Testing funcs

extension AppLaunchProfiler {
    /// Returns the current pending instances count.
    static var currentPendingInstances: Int {
        lock.lock()
        defer { lock.unlock() }
        return pendingInstances
    }

    /// Resets the pending instances counter.
    static func resetPendingInstances() {
        lock.lock()
        defer { lock.unlock() }
        pendingInstances = 0
    }
}

extension ProfilingContext.Status {
    static var current: Self { .init(o2_ctor_profiler_get_status()) }

    init(_ status: o2_ctor_profiler_status_t) {
        switch status {
        case CTOR_PROFILER_STATUS_NOT_STARTED:
            self = .stopped(reason: .notStarted)
        case CTOR_PROFILER_STATUS_RUNNING:
            self = .running
        case CTOR_PROFILER_STATUS_STOPPED:
            self = .stopped(reason: .manual)
        case CTOR_PROFILER_STATUS_TIMEOUT:
            self = .stopped(reason: .timeout)
        case CTOR_PROFILER_STATUS_PREWARMED:
            self = .stopped(reason: .prewarmed)
        case CTOR_PROFILER_STATUS_SAMPLED_OUT:
            self = .stopped(reason: .sampledOut)
        case CTOR_PROFILER_STATUS_ALLOCATION_FAILED:
            self = .error(reason: .memoryAllocationFailed)
        case CTOR_PROFILER_STATUS_ALREADY_STARTED:
            self = .error(reason: .alreadyStarted)
        default:
            self = .unknown
        }
    }
}

#endif
