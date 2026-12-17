/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
#include <sys/wait.h>
@import OpenObserveCore;
@import OpenObserveTrace;

#import <Foundation/Foundation.h>

@interface MockDelegate : NSObject <NSURLSessionDataDelegate>
@end

@implementation MockDelegate
@end

@interface O2URLSessionInstrumentationTests_apiTests : XCTestCase
@end

@implementation O2URLSessionInstrumentationTests_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"

- (void)setUp {
    [super setUp];

    O2Configuration *configuration = [[O2Configuration alloc] initWithClientToken:@"abc" env:@"def"];
    [O2OpenObserve initializeWithConfiguration:configuration trackingConsent:[O2TrackingConsent notGranted]];

    O2TraceConfiguration *config = [[O2TraceConfiguration alloc] init];
    O2TraceFirstPartyHostsTracing *tracing = [[O2TraceFirstPartyHostsTracing alloc] initWithHosts:[NSSet new] sampleRate:20];
    O2TraceURLSessionTracking *urlSessionTracking = [[O2TraceURLSessionTracking alloc] initWithFirstPartyHostsTracing:tracing];
    [config setURLSessionTracking:urlSessionTracking];
    [O2Trace enableWith:config];
}

- (void)tearDown {
    [super tearDown];

    [O2OpenObserve clearAllData];
    [O2OpenObserve flushAndDeinitialize];
}

- (void)testWorkflow {
    XCTestExpectation *expectation = [self expectationWithDescription:@"task completed"];
    O2URLSessionInstrumentationConfiguration *config = [[O2URLSessionInstrumentationConfiguration alloc] initWithDelegateClass:[MockDelegate class]];
    [O2URLSessionInstrumentation enableDurationBreakdownWith:config];

    NSURLSession *session = [NSURLSession sessionWithConfiguration:[NSURLSessionConfiguration defaultSessionConfiguration]
                                                          delegate:[MockDelegate new] delegateQueue:nil];
    NSURLSessionTask *task = [session dataTaskWithURL:[NSURL URLWithString:@"https://status.openobserve.ai"]
                                    completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
        [expectation fulfill];
    }];
    [task resume];

    [self waitForExpectationsWithTimeout:10 handler:nil];

    [O2URLSessionInstrumentation disableWithDelegateClass:[MockDelegate class]];
}

#pragma clang diagnostic pop

@end
