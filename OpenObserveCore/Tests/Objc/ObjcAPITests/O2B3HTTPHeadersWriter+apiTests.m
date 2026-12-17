/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveTrace;

@interface O2B3HTTPHeadersWriter_apiTests : XCTestCase
@end

/*
 * Objc APIs smoke tests - only check if the interface is available to Objc.
 */
@implementation O2B3HTTPHeadersWriter_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"

- (void)testInitWithSamplingRate {
    [[O2B3HTTPHeadersWriter alloc] initWithInjectEncoding:O2InjectEncodingSingle
                                    traceContextInjection:O2TraceContextInjectionAll];
}

#pragma clang diagnostic pop

@end
