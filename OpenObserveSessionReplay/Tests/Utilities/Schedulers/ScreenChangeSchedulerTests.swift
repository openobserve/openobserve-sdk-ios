/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

#if os(iOS)
import QuartzCore
import TestUtilities
import XCTest

@testable import OpenObserveSessionReplay

final class ScreenChangeSchedulerTests: XCTestCase {
    private let telemetryMock = TelemetryMock()
    private let testTimerScheduler = TestTimerScheduler(now: 0)
    // swiftlint:disable:next implicitly_unwrapped_optional
    private var screenChangeScheduler: ScreenChangeScheduler!

    override func setUp() {
        super.setUp()
        screenChangeScheduler = ScreenChangeScheduler(
            minimumInterval: 0.1,
            telemetry: telemetryMock,
            timerScheduler: testTimerScheduler
        )
    }

    override func tearDown() {
        screenChangeScheduler.stop()
        screenChangeScheduler = nil
        super.tearDown()
    }

    func testScheduledOperationsExecuteOnScreenChanges() {
        // given
        let layer = CALayer()
        let operationExecuted = self.expectation(description: "operation executed")

        screenChangeScheduler.schedule { operationExecuted.fulfill() }
        screenChangeScheduler.start()

        // when
        layer.display()
        testTimerScheduler.advance(by: 0.1)

        // then
        wait(for: [operationExecuted], timeout: 0.5)
    }

    func testMultipleOperationsExecute() {
        // given
        let layer = CALayer()
        let operationExecuted = self.expectation(description: "operation executed")
        operationExecuted.expectedFulfillmentCount = 3

        screenChangeScheduler.schedule { operationExecuted.fulfill() }
        screenChangeScheduler.schedule { operationExecuted.fulfill() }
        screenChangeScheduler.schedule { operationExecuted.fulfill() }
        screenChangeScheduler.start()

        // when
        layer.display()
        testTimerScheduler.advance(by: 0.1)

        // then
        wait(for: [operationExecuted], timeout: 0.5)
    }

    func testStop_keepsTheWrapperAnotherSDKInstalledOnTheSameMethod() throws {
        // given
        screenChangeScheduler.start()
        let foreignWrapper = try ForeignDisplayWrapper()
        defer { foreignWrapper.remove() }

        // when
        screenChangeScheduler.stop()
        CALayer().display()

        // then
        XCTAssertTrue(foreignWrapper.isInstalled)
        XCTAssertEqual(foreignWrapper.callCount, 1)
    }

    func testOperationsDoNotExecuteWhileStopped_andResumeAfterStart() {
        // given
        let layer = CALayer()
        var executions = 0
        screenChangeScheduler.schedule { executions += 1 }
        screenChangeScheduler.start()
        screenChangeScheduler.stop()

        // when
        layer.display()
        testTimerScheduler.advance(by: 0.1)

        // then
        XCTAssertEqual(executions, 0)

        // when
        screenChangeScheduler.start()
        layer.display()
        testTimerScheduler.advance(by: 0.1)

        // then
        XCTAssertEqual(executions, 1)
    }
}
#endif
