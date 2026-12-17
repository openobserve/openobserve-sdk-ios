/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveRUM;
@import OpenObserveInternal;

// MARK: - O2NetworkSettledResourcePredicate

@interface CustomDDNetworkSettledResourcePredicate: NSObject
@end

@interface CustomDDNetworkSettledResourcePredicate () <O2NetworkSettledResourcePredicate>
@end

@implementation CustomDDNetworkSettledResourcePredicate
- (BOOL)isInitialResourceFrom:(O2TNSResourceParams * _Nonnull)resourceParams { return YES; }
@end

// MARK: - O2NextViewActionPredicate

@interface CustomDDNextViewActionPredicate: NSObject
@end

@interface CustomDDNextViewActionPredicate () <O2NextViewActionPredicate>
@end

@implementation CustomDDNextViewActionPredicate
- (BOOL)isLastActionFrom:(O2INVActionParams * _Nonnull)actionParams { return YES; }
@end

#if !TARGET_OS_WATCH

// MARK: - O2UIKitRUMViewsPredicate

@interface CustomDDUIKitRUMViewsPredicate: NSObject
@end

@interface CustomDDUIKitRUMViewsPredicate () <O2UIKitRUMViewsPredicate>
@end

@implementation CustomDDUIKitRUMViewsPredicate
- (O2RUMView * _Nullable)rumViewFor:(UIViewController * _Nonnull)viewController { return nil; }
@end

// MARK: - O2UIKitRUMActionsPredicate

@interface CustomDDUIKitRUMActionsPredicate: NSObject
@end

@interface CustomDDUIKitRUMActionsPredicate () <O2UIKitRUMActionsPredicate>
@end

@implementation CustomDDUIKitRUMActionsPredicate
- (O2RUMAction * _Nullable)rumActionWithTargetView:(UIView * _Nonnull)targetView { return nil; }
- (O2RUMAction * _Nullable)rumActionWithPress:(enum UIPressType)type targetView:(UIView * _Nonnull)targetView { return nil; }

@end

#endif

// MARK: - O2RUM tests

@interface O2RUM_apiTests : XCTestCase
@end

/*
 * Objc APIs smoke tests - minimal assertions, mainly check if the interface is available to Objc.
 */
@implementation O2RUM_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"

- (void)testDDRUMAPI {
    O2RUMConfiguration *config = [[O2RUMConfiguration alloc] initWithApplicationID:@"app-id"];
    [O2RUM enableWith:config];
}

- (void)testDDRUMConfigurationAPI {
    O2RUMConfiguration *config = [[O2RUMConfiguration alloc] initWithApplicationID:@"app-id"];
    XCTAssertEqual(config.applicationID, @"app-id");

    XCTAssertEqual(config.sessionSampleRate, 100);
    config.sessionSampleRate = 10;
    XCTAssertEqual(config.sessionSampleRate, 10);

    XCTAssertEqual(config.telemetrySampleRate, 20);
    config.telemetrySampleRate = 30;
    XCTAssertEqual(config.telemetrySampleRate, 30);

    XCTAssertNotNil(config.networkSettledResourcePredicate);
    CustomDDNetworkSettledResourcePredicate *tnsPredicate = [CustomDDNetworkSettledResourcePredicate new];
    config.networkSettledResourcePredicate = tnsPredicate;
    XCTAssertIdentical(config.networkSettledResourcePredicate, tnsPredicate);

    O2TimeBasedTNSResourcePredicate *defaultTNSPredicate = [[O2TimeBasedTNSResourcePredicate alloc] initWithThreshold:0.2];
    config.networkSettledResourcePredicate = defaultTNSPredicate;
    XCTAssertNotNil(config.networkSettledResourcePredicate);

    XCTAssertNotNil(config.nextViewActionPredicate);
    CustomDDNextViewActionPredicate *invPredicate = [CustomDDNextViewActionPredicate new];
    config.nextViewActionPredicate = invPredicate;
    XCTAssertIdentical(config.nextViewActionPredicate, invPredicate);

    O2TimeBasedINVActionPredicate *defaultINVPredicate = [[O2TimeBasedINVActionPredicate alloc] initWithMaxTimeToNextView:5.0];
    config.nextViewActionPredicate = defaultINVPredicate;
    XCTAssertNotNil(config.nextViewActionPredicate);

#if !TARGET_OS_WATCH
    XCTAssertNil(config.uiKitViewsPredicate);
    CustomDDUIKitRUMViewsPredicate *viewsPredicate = [CustomDDUIKitRUMViewsPredicate new];
    config.uiKitViewsPredicate = viewsPredicate;
    XCTAssertIdentical(config.uiKitViewsPredicate, viewsPredicate);

    XCTAssertNil(config.uiKitActionsPredicate);
    CustomDDUIKitRUMActionsPredicate *actionsPredicate = [CustomDDUIKitRUMActionsPredicate new];
    config.uiKitActionsPredicate = actionsPredicate;
    XCTAssertIdentical(config.uiKitActionsPredicate, actionsPredicate);

    XCTAssertNil(config.swiftUIViewsPredicate);
    O2DefaultSwiftUIRUMViewsPredicate *swiftUIViewsPredicate = [O2DefaultSwiftUIRUMViewsPredicate new];
    config.swiftUIViewsPredicate = swiftUIViewsPredicate;
    XCTAssertIdentical(config.swiftUIViewsPredicate, swiftUIViewsPredicate);

    XCTAssertNil(config.swiftUIActionsPredicate);
    O2DefaultSwiftUIRUMActionsPredicate *swiftUIActionsPredicate = [[O2DefaultSwiftUIRUMActionsPredicate alloc] initWithIsLegacyDetectionEnabled:YES];
    config.swiftUIActionsPredicate = swiftUIActionsPredicate;
    XCTAssertIdentical(config.swiftUIActionsPredicate, swiftUIActionsPredicate);
#endif

    O2RUMURLSessionTracking *urlSessionTracking = [O2RUMURLSessionTracking new];
    O2RUMFirstPartyHostsTracing *tracing;
    tracing = [[O2RUMFirstPartyHostsTracing alloc] initWithHosts:[NSSet new] sampleRate:20];
    tracing = [[O2RUMFirstPartyHostsTracing alloc] initWithHosts:[NSSet new]];
    tracing = [[O2RUMFirstPartyHostsTracing alloc] initWithHostsWithHeaderTypes:@{}];
    tracing = [[O2RUMFirstPartyHostsTracing alloc] initWithHostsWithHeaderTypes:@{} sampleRate:20];
    [urlSessionTracking setFirstPartyHostsTracing:tracing];
    [urlSessionTracking setResourceAttributesProvider:^NSDictionary<NSString *,id> * _Nullable(NSURLRequest * _Nonnull request,
                                                                                                NSURLResponse * _Nullable response,
                                                                                                NSData * _Nullable data,
                                                                                                NSError * _Nullable error) {
        return @{};
    }];

    XCTAssertTrue(config.trackFrustrations);
    config.trackFrustrations = NO;
    XCTAssertFalse(config.trackFrustrations);

    XCTAssertFalse(config.trackBackgroundEvents);
    config.trackBackgroundEvents = YES;
    XCTAssertTrue(config.trackBackgroundEvents);

    XCTAssertEqual(config.longTaskThreshold, 0.1);
    config.longTaskThreshold = 1;
    XCTAssertEqual(config.longTaskThreshold, 1);

    XCTAssertEqual(config.appHangThreshold, 0);
    config.appHangThreshold = 1;
    XCTAssertEqual(config.appHangThreshold, 1);

    XCTAssertEqual(config.vitalsUpdateFrequency, O2RUMVitalsFrequencyAverage);
    config.vitalsUpdateFrequency = O2RUMVitalsFrequencyFrequent;
    XCTAssertEqual(config.vitalsUpdateFrequency, O2RUMVitalsFrequencyFrequent);
    config.vitalsUpdateFrequency = O2RUMVitalsFrequencyNever;
    XCTAssertEqual(config.vitalsUpdateFrequency, O2RUMVitalsFrequencyNever);

    [config setViewEventMapper:^O2RUMViewEvent * _Nonnull(O2RUMViewEvent * _Nonnull viewEvent) {
        viewEvent.view.url = @"";
        return viewEvent;
    }];
    [config setResourceEventMapper:^O2RUMResourceEvent * _Nullable(O2RUMResourceEvent * _Nonnull resourceEvent) {
        resourceEvent.resource.url = @"";
        return resourceEvent;
    }];
    [config setActionEventMapper:^O2RUMActionEvent * _Nullable(O2RUMActionEvent * _Nonnull actionEvent) {
        return nil;
    }];
    [config setErrorEventMapper:^O2RUMErrorEvent * _Nullable(O2RUMErrorEvent * _Nonnull errorEvent) {
        return nil;
    }];
    [config setLongTaskEventMapper:^O2RUMLongTaskEvent * _Nullable(O2RUMLongTaskEvent * _Nonnull longTaskEvent) {
        return nil;
    }];

    XCTAssertNil(config.onSessionStart);
    config.onSessionStart = ^(NSString * _Nonnull uuid, BOOL discarded) {};
    XCTAssertNotNil(config.onSessionStart);

    XCTAssertNil(config.customEndpoint);
    config.customEndpoint = [NSURL new];
    XCTAssertNotNil(config.customEndpoint);

    XCTAssertTrue(config.trackAnonymousUser);
    config.trackAnonymousUser = NO;
    XCTAssertFalse(config.trackAnonymousUser);

#if !TARGET_OS_WATCH
    XCTAssertTrue(config.trackMemoryWarnings);
    config.trackMemoryWarnings = NO;
    XCTAssertFalse(config.trackMemoryWarnings);

    XCTAssertFalse(config.collectAccessibility);
    config.collectAccessibility = YES;
    XCTAssertTrue(config.collectAccessibility);
#endif
}

#pragma clang diagnostic pop

@end
