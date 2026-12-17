/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveInternal;

@interface O2InternalLogger_apiTests : XCTestCase
@end

/*
 * `O2InternalLogger` APIs smoke tests - only check if the interface is available to Objc.
 */
@implementation O2InternalLogger_apiTests

- (void)testDDInternalLogger {

    [O2InternalLogger consolePrint:@"" :O2CoreLoggerLevelWarn];
    [O2InternalLogger telemetryDebugWithId:@"" message:@""];
    [O2InternalLogger telemetryErrorWithId:@"" message:@"" kind:@"" stack:@""];
}

@end
