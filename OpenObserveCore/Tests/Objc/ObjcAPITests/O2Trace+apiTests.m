/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveTrace;

@interface O2Trace_apiTests : XCTestCase
@end

/*
 * Objc APIs smoke tests - minimal assertions, mainly check if the interface is available to Objc.
 */
@implementation O2Trace_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"
#pragma clang diagnostic ignored "-Wunused-variable"

- (void)testDDTraceAPI {
    O2TraceConfiguration *config = [[O2TraceConfiguration alloc] init];
    [O2Trace enableWith:config];
}

- (void)testDDTraceConfigurationAPI {
    O2TraceConfiguration *config = [[O2TraceConfiguration alloc] init];

    XCTAssertEqual(config.sampleRate, 100);
    config.sampleRate = 10;
    XCTAssertEqual(config.sampleRate, 10);

    XCTAssertNil(config.service);
    config.service = @"custom-service";
    XCTAssertNotNil(config.service);

    XCTAssertNil(config.tags);
    config.tags = @{};
    XCTAssertNotNil(config.tags);

    O2TraceFirstPartyHostsTracing *tracing;
    tracing = [[O2TraceFirstPartyHostsTracing alloc] initWithHosts:[NSSet new] sampleRate:20];
    tracing = [[O2TraceFirstPartyHostsTracing alloc] initWithHosts:[NSSet new]];
    tracing = [[O2TraceFirstPartyHostsTracing alloc] initWithHostsWithHeaderTypes:@{}];
    tracing = [[O2TraceFirstPartyHostsTracing alloc] initWithHostsWithHeaderTypes:@{} sampleRate:20];
    O2TraceURLSessionTracking *urlSessionTracking = [[O2TraceURLSessionTracking alloc] initWithFirstPartyHostsTracing:tracing];

    config.bundleWithRumEnabled = NO;
    XCTAssertFalse(config.bundleWithRumEnabled);

    config.networkInfoEnabled = YES;
    XCTAssertTrue(config.networkInfoEnabled);

    XCTAssertNil(config.customEndpoint);
    config.customEndpoint = [NSURL new];
    XCTAssertNotNil(config.customEndpoint);
}

- (void)testDDTracerAPI {
    id<O2OTSpan> rootSpan = [[O2Tracer shared] startRootSpan:@"" tags:NULL startTime:NULL customSampleRate:NULL];
    [rootSpan setActive];
    [[O2Tracer shared] startSpan:@""];
    [[O2Tracer shared] startSpan:@"" tags:@{}];
    [[O2Tracer shared] startSpan:@"" childOf:NULL];
    id<O2OTSpan> span = [[O2Tracer shared] startSpan:@"" childOf:NULL tags:NULL startTime:NULL];
    [span finish];
    [span finishWithTime:NULL];
}

#pragma clang diagnostic pop

@end
