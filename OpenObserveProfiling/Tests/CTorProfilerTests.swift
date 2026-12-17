/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

#if !os(watchOS)
import XCTest
import OpenObserveInternal
import OpenObserveMachProfiler

final class CTorProfilerTests: XCTestCase {
    override func tearDown() {
        super.tearDown()
        o2_ctor_profiler_stop()
        o2_ctor_profiler_destroy()
    }

    // MARK: - State Management Tests

    func testCtorProfiler_initiallyNotStarted() {
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_NOT_CREATED, "Constructor profiler should not be started initially")
    }

    func testCtorProfiler_startTesting_withValidSampleRate_startsSuccessfully() {
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING, "Profiler should be running after starting with valid sample rate")
    }

    func testCtorProfiler_startTesting_withZeroSampleRate_doesNotStart() {
        o2_ctor_profiler_start_testing(0, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_SAMPLED_OUT, "Profiler should not start with zero sample rate")
    }

    func testCtorProfiler_startTesting_withSampleRateAbove100_startsSuccessfully() {
        o2_ctor_profiler_start_testing(150, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING, "Profiler should start successfully with sample rate above 100")
    }

    func testCtorProfiler_startTesting_withCustomTimeout() {
        o2_ctor_profiler_start_testing(100, false, 1.seconds.dd.toInt64Nanoseconds) // 1 second timeout
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING, "Profiler should start with custom timeout")
    }

    func testCtorProfiler_startTesting_withPrewarming_doesNotStart() {
        o2_ctor_profiler_start_testing(100, true, 5.seconds.dd.toInt64Nanoseconds) // prewarming = true
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_PREWARMED, "Profiler should not start when prewarming is active")
    }

    func testCtorProfiler_stop_whenRunning_stopsSuccessfully() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING, "Profiler should be running")

        // When
        o2_ctor_profiler_stop()

        // Then
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_STOPPED, "Profiler should be stopped after calling stop")
    }

    func testCtorProfiler_stop_whenNotRunning_doesNotCrash() {
        // Given
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_NOT_CREATED, "Precondition: profiler should not be running")

        // When/Then - should not crash
        o2_ctor_profiler_stop()
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_NOT_CREATED, "Status should remain unchanged")
    }

    func testCtorProfiler_multipleStops_doesNotCrash() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        o2_ctor_profiler_stop()
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_STOPPED, "Profiler should be stopped")

        // When/Then - should not crash
        o2_ctor_profiler_stop()
        o2_ctor_profiler_stop()
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_STOPPED, "Status should remain stopped")
    }

    // MARK: - Profile Data Management Tests

    func testCtorProfiler_getProfile_whenNotStarted_returnsNil() {
        // Given
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_NOT_CREATED, "Precondition: profiler should not be started")

        // When/Then
        XCTAssertNil(o2_ctor_profiler_get_profile(), "Profile should be nil when profiler was never started")
    }

    func testCtorProfiler_getProfile_whenRunning_returnsValidProfile() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING, "Profiler should be running")

        // Allow some time for sampling to occur
        Thread.sleep(forTimeInterval: 0.1)

        // When
        let profile = o2_ctor_profiler_get_profile()

        // Then
        XCTAssertNotNil(profile, "Profile should be available when profiler is running")
    }

    func testCtorProfiler_getProfile_afterStopping_returnsValidProfile() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING, "Profiler should be running")

        // Allow some time for sampling
        Thread.sleep(forTimeInterval: 0.1)

        o2_ctor_profiler_stop()
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_STOPPED, "Profiler should be stopped")

        // When
        let profile = o2_ctor_profiler_get_profile()

        // Then
        XCTAssertNotNil(profile, "Profile should still be available after stopping")
    }

    func testCtorProfiler_destroy_clearsAllData() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        Thread.sleep(forTimeInterval: 0.1)

        o2_ctor_profiler_stop()
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_STOPPED, "Profiler should be stopped")

        let profile = o2_ctor_profiler_get_profile()
        XCTAssertNotNil(profile, "Profile should be available before destroying")

        // When
        o2_ctor_profiler_destroy()

        // Then
        XCTAssertNil(o2_ctor_profiler_get_profile(), "Profile should be nil after destroying")
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_NOT_CREATED, "Status should be reset to not created")
    }

    func testCtorProfiler_destroy_whenNotStarted_doesNotCrash() {
        // Given
        XCTAssertNil(o2_ctor_profiler_get_profile(), "Precondition: no profile should exist")

        // When/Then - should not crash
        o2_ctor_profiler_destroy()
        XCTAssertNil(o2_ctor_profiler_get_profile(), "Profile should still be nil")
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_NOT_CREATED, "Profiler Status should be not created")
    }

    func testCtorProfiler_multipleDestroy_doesNotCrash() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        Thread.sleep(forTimeInterval: 0.1)

        // When
        o2_ctor_profiler_stop()
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_STOPPED, "Profiler should be stopped")

        o2_ctor_profiler_destroy()
        XCTAssertNil(o2_ctor_profiler_get_profile(), "Profile should be nil after destroying")

        // Then - should not crash
        o2_ctor_profiler_destroy()
        o2_ctor_profiler_destroy()
        XCTAssertNil(o2_ctor_profiler_get_profile(), "Profile should remain nil")
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_NOT_CREATED, "Status should be reset to not created")
    }

    func testCtorProfiler_statusCodes_prewarmed() {
        o2_ctor_profiler_start_testing(100, true, 5.seconds.dd.toInt64Nanoseconds) // prewarming = true
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_PREWARMED, "Should return PREWARMED status when prewarming is true")
    }

    // MARK: - Concurrency Tests

    func testConcurrentStop_doesNotCrash() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING)

        let concurrentOperations = 10
        let expectation = expectation(description: "All concurrent stops complete")
        expectation.expectedFulfillmentCount = concurrentOperations

        // When
        DispatchQueue.concurrentPerform(iterations: concurrentOperations) { index in
            o2_ctor_profiler_stop()
            expectation.fulfill()
        }

        // Then
        wait(for: [expectation], timeout: 0.1)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_STOPPED)
    }

    func testConcurrentGetStatus_doesNotCrash() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING)

        let concurrentOperations = 100
        let expectation = expectation(description: "All concurrent status checks complete")
        expectation.expectedFulfillmentCount = concurrentOperations

        // When
        DispatchQueue.concurrentPerform(iterations: concurrentOperations) { index in
            o2_ctor_profiler_get_status()
            expectation.fulfill()
        }

        // Then
        wait(for: [expectation], timeout: 0.1)
    }

    func testConcurrentGetProfile_doesNotCrash() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING)
        Thread.sleep(forTimeInterval: 0.1) // Allow some sampling

        let concurrentOperations = 50
        let expectation = expectation(description: "All concurrent profile fetches complete")
        expectation.expectedFulfillmentCount = 50

        // When
        DispatchQueue.concurrentPerform(iterations: concurrentOperations) { index in
            o2_ctor_profiler_get_profile()
            expectation.fulfill()
        }

        // Then
        wait(for: [expectation], timeout: 0.1)
    }

    func testConcurrentDestroy_doesNotCrash() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        XCTAssertEqual(o2_ctor_profiler_get_status(), CTOR_PROFILER_STATUS_RUNNING)
        Thread.sleep(forTimeInterval: 0.1) // Allow some sampling
        o2_ctor_profiler_stop()

        let concurrentOperations = 10
        let expectation = expectation(description: "All concurrent destroys complete")
        expectation.expectedFulfillmentCount = concurrentOperations

        // When
        DispatchQueue.concurrentPerform(iterations: concurrentOperations) { index in
            o2_ctor_profiler_destroy()
            expectation.fulfill()
        }

        // Then
        wait(for: [expectation], timeout: 0.1)
        XCTAssertNil(o2_ctor_profiler_get_profile())
    }

    func testConcurrentMixedOperations_doesNotCrash() {
        // Given
        o2_ctor_profiler_start_testing(100, false, 5.seconds.dd.toInt64Nanoseconds)
        Thread.sleep(forTimeInterval: 0.1) // Allow some sampling

        let concurrentOperations = 50
        let expectation = expectation(description: "All concurrent mixed operations complete")
        expectation.expectedFulfillmentCount = concurrentOperations

        // When
        DispatchQueue.concurrentPerform(iterations: concurrentOperations) { index in
            switch index % 4 {
            case 0:
                o2_ctor_profiler_stop()
            case 1:
                o2_ctor_profiler_get_status()
            case 2:
                o2_ctor_profiler_get_profile()
            case 3:
                o2_ctor_profiler_destroy()
            default:
                break
            }
            expectation.fulfill()
        }

        // Then
        wait(for: [expectation], timeout: 0.1)
    }
}
#endif // !os(watchOS)
