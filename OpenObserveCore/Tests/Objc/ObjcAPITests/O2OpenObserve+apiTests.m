/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveCore;
@import OpenObserveInternal;

@interface O2OpenObserve_apiTests : XCTestCase
@end

/*
 * Objc APIs smoke tests - only check if the interface is available to Objc.
 */
@implementation O2OpenObserve_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"

- (void)testDDTrackingConsentAPI {
    [O2TrackingConsent granted];
    [O2TrackingConsent notGranted];
    [O2TrackingConsent pending];
}

- (void)testDDOpenObserve {
    O2Configuration *configuration = [[O2Configuration alloc] initWithClientToken:@"abc" env:@"def"];

    [O2OpenObserve initializeWithConfiguration:configuration trackingConsent:[O2TrackingConsent notGranted]];

    [O2OpenObserve isInitialized];

    O2CoreLoggerLevel verbosity = [O2OpenObserve verbosityLevel];
    [O2OpenObserve setVerbosityLevel:verbosity];

    [O2OpenObserve setUserInfoWithUserId:@"" name:@"" email:@"" extraInfo:@{}];
    [O2OpenObserve addUserExtraInfo:@{}];
    [O2OpenObserve setTrackingConsentWithConsent:[O2TrackingConsent notGranted]];

    [O2OpenObserve clearAllData];
    [O2OpenObserve stopInstance];
}

#pragma clang diagnostic pop

@end
