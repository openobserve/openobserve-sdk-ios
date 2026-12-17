/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveLogs;

@interface O2Logs_apiTests : XCTestCase
@end

/*
 * Objc API for smoke tests - minimal assertions, mainly check if the interface is available to Objc.
 */
@implementation O2Logs_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"
#pragma clang diagnostic ignored "-Wunused-variable"

- (void)testDDLogsAPI {
    O2LogsConfiguration *config = [[O2LogsConfiguration alloc] init];
    [O2Logs enableWith:config];

    [O2Logs addAttributeForKey:@"key1" value:@"value"];
    [O2Logs addAttributeForKey:@"key2" value:@1];
    [O2Logs addAttributeForKey:@"key3" value:@YES];
    [O2Logs addAttributeForKey:@"key4" value:@[@"array"]];
    [O2Logs addAttributeForKey:@"key5" value:@{@"key": @"value"}];

    [O2Logs removeAttributeForKey:@"key1"];
    [O2Logs removeAttributeForKey:@"keyNotAdded"];
}

- (void)testDDLogsConfigurationAPI {
    O2LogsConfiguration *config = [[O2LogsConfiguration alloc] initWithCustomEndpoint:nil];

    XCTAssertNil(config.customEndpoint);
    config.customEndpoint = [NSURL URLWithString:@"custom-endpoint"];
    XCTAssertNotNil(config.customEndpoint);

    [config setEventMapper:^O2LogEvent * (O2LogEvent* logEvent) {
        logEvent.message = @"log message";
        return logEvent;
    }];
}

- (void)testDDLoggerAPI {
    O2LoggerConfiguration *config = [[O2LoggerConfiguration alloc] init];

    O2Logger* logger = [O2Logger createWith:config];
    [logger addAttributeForKey:@"key" value:@"value"];
    [logger removeAttributeForKey:@"key"];
    [logger addTagWithKey:@"key" value:@"value"];
    [logger removeTagWithKey:@"key"];
    [logger addWithTag:@"foo"];
    [logger removeWithTag:@"foo"];

    [logger debug:@"debug"];
    [logger debug:@"debug" attributes:@{}];
    [logger debug:@"debug" error: [NSError errorWithDomain:NSCocoaErrorDomain code:-1 userInfo:nil] attributes:@{}];
    [logger info:@"info"];
    [logger info:@"info" attributes:@{}];
    [logger info:@"info" error: [NSError errorWithDomain:NSCocoaErrorDomain code:-1 userInfo:nil] attributes:@{}];
    [logger notice:@"notice"];
    [logger notice:@"notice" attributes:@{}];
    [logger notice:@"notice" error: [NSError errorWithDomain:NSCocoaErrorDomain code:-1 userInfo:nil] attributes:@{}];
    [logger warn:@"warn"];
    [logger warn:@"warn" attributes:@{}];
    [logger warn:@"warn" error: [NSError errorWithDomain:NSCocoaErrorDomain code:-1 userInfo:nil] attributes:@{}];
    [logger error:@"error"];
    [logger error:@"error" attributes:@{}];
    [logger error:@"error" error: [NSError errorWithDomain:NSCocoaErrorDomain code:-1 userInfo:nil] attributes:@{}];
    [logger critical:@"critical"];
    [logger critical:@"critical" attributes:@{}];
    [logger critical:@"critical" error: [NSError errorWithDomain:NSCocoaErrorDomain code:-1 userInfo:nil] attributes:@{}];
}

- (void)testDDLoggerConfigurationAPI {
    O2LoggerConfiguration *config = [[O2LoggerConfiguration alloc]
                                     initWithService:nil
                                     name:nil
                                     networkInfoEnabled:NO
                                     bundleWithRumEnabled:NO
                                     bundleWithTraceEnabled:NO
                                     remoteSampleRate:0
                                     remoteLogThreshold:O2LogLevelDebug
                                     printLogsToConsole:NO];

    XCTAssertNil(config.service);
    config.service = @"service";
    XCTAssertNotNil(config.service);

    XCTAssertNil(config.name);
    config.name = @"name";
    XCTAssertNotNil(config.name);

    XCTAssertFalse(config.networkInfoEnabled);
    config.networkInfoEnabled = YES;
    XCTAssertTrue(config.networkInfoEnabled);

    XCTAssertFalse(config.bundleWithRumEnabled);
    config.bundleWithRumEnabled = YES;
    XCTAssertTrue(config.bundleWithRumEnabled);

    XCTAssertFalse(config.bundleWithTraceEnabled);
    config.bundleWithTraceEnabled = YES;
    XCTAssertTrue(config.bundleWithTraceEnabled);

    XCTAssertEqual(config.remoteSampleRate, 0);
    config.remoteSampleRate = 100;
    XCTAssertEqual(config.remoteSampleRate, 100);

    XCTAssertEqual(config.remoteLogThreshold, O2LogLevelDebug);
    config.remoteLogThreshold = O2LogLevelError;
    XCTAssertEqual(config.remoteLogThreshold, O2LogLevelError);

    XCTAssertFalse(config.printLogsToConsole);
    config.printLogsToConsole = YES;
    XCTAssertTrue(config.printLogsToConsole);
}


#pragma clang diagnostic pop

@end

