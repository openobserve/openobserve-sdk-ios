/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

// MARK: - Overview
//
// Adapter that bridges `ScreenChangeMonitor` to the Scheduler protocol.
//
// This scheduler executes the scheduled operations when screen changes are detected
// (display, draw, layout), rate-limited to a minimum interval. Unlike timer-based
// scheduling, this approach executes operations only when visual changes occur,
// reducing unnecessary work.

#if os(iOS)
import Foundation
import OpenObserveInternal

internal final class ScreenChangeScheduler: Scheduler {
    let queue: Queue = MainQueue()

    private let minimumInterval: TimeInterval
    private let telemetry: Telemetry
    private let timerScheduler: any TimerScheduler

    private var monitor: ScreenChangeMonitor?
    private var operations: [() -> Void] = []

    init(
        minimumInterval: TimeInterval,
        telemetry: Telemetry,
        timerScheduler: any TimerScheduler = .dispatchSource
    ) {
        self.minimumInterval = minimumInterval
        self.telemetry = telemetry
        self.timerScheduler = timerScheduler
    }

    func schedule(operation: @escaping () -> Void) {
        queue.run {
            self.operations.append(operation)
        }
    }

    func start() {
        queue.run {
            if self.monitor == nil {
                do {
                    self.monitor = try ScreenChangeMonitor(
                        minimumDeliveryInterval: self.minimumInterval,
                        timerScheduler: self.timerScheduler
                    ) { [weak self] snapshot in
                        self?.screenDidChange(snapshot)
                    }
                } catch {
                    self.telemetry.error("[SR] Could not create ScreenChangeMonitor", error: error)
                }
            }
            self.monitor?.start()
        }
    }

    /// The monitor is kept so its swizzle stays installed; dropping it would unswizzle and
    /// discard a wrapper another SDK installed above ours.
    func stop() {
        queue.run {
            self.monitor?.stop()
        }
    }

    private func screenDidChange(_ snapshot: CALayerChangeSnapshot) {
        // ScreenChangeMonitor notifies on the main thread
        DD.logger.debug("Screen changed: \(snapshot)")
        operations.forEach { $0() }
    }
}
#endif
