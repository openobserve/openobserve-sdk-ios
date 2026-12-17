/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveRUM;
@import OpenObserveInternal;

@interface O2RUMMonitor_apiTests : XCTestCase
@end

/*
 * Objc APIs smoke tests - only check if the interface is available to Objc.
 */
@implementation O2RUMMonitor_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"

#if !TARGET_OS_WATCH
- (void)testDDRUMViewAPI {
    O2RUMView *view = [[O2RUMView alloc] initWithName:@"abc" attributes:@{@"foo": @"bar"}];
    XCTAssertEqual(view.name, @"abc");
    XCTAssertNotNil(view.attributes[@"foo"]); // TODO: RUMM-1583 assert with `XCTAssertEqual`
}

- (void)testDDRUMActionAPI {
    O2RUMAction *action = [[O2RUMAction alloc] initWithName:@"abc" attributes:@{@"foo": @"bar"}];
    XCTAssertEqual(action.name, @"abc");
    XCTAssertNotNil(action.attributes[@"foo"]); // TODO: RUMM-1583 assert with `XCTAssertEqual`
}
#endif

- (void)testDDRUMErrorSourceAPI {
    O2RUMErrorSourceSource; O2RUMErrorSourceNetwork; O2RUMErrorSourceWebview; O2RUMErrorSourceConsole; O2RUMErrorSourceCustom;
}

- (void)testDDRUMActionTypeAPI {
    O2RUMActionTypeTap; O2RUMActionTypeScroll; O2RUMActionTypeSwipe; O2RUMActionTypeCustom;
}

- (void)testDDRUMResourceTypeAPI {
    O2RUMResourceTypeImage; O2RUMResourceTypeXhr; O2RUMResourceTypeBeacon; O2RUMResourceTypeCss; O2RUMResourceTypeDocument;
    O2RUMResourceTypeFetch; O2RUMResourceTypeFont; O2RUMResourceTypeJs; O2RUMResourceTypeMedia; O2RUMResourceTypeOther;
    O2RUMResourceTypeNative;
}

- (void)testDDRUMMethodAPI {
    O2RUMMethodPost; O2RUMMethodGet; O2RUMMethodHead; O2RUMMethodPut; O2RUMMethodDelete; O2RUMMethodPatch; O2RUMMethodConnect;
    O2RUMMethodTrace; O2RUMMethodOptions;
}

- (void)testDDRUMFeatureOperationFailureReasonAPI {
    O2RUMFeatureOperationFailureReasonError; O2RUMFeatureOperationFailureReasonAbandoned; O2RUMFeatureOperationFailureReasonOther;
}

- (void)testDDRUMMonitorAPI {
    O2RUMMonitor *monitor = [O2RUMMonitor shared];
    [monitor currentSessionIDWithCompletion:^(NSString * _Nullable sessionID) {}];
    [monitor stopSession];
    [monitor reportAppFullyDisplayed];

    [monitor addViewAttributeForKey:@"key" value: @"value"];
    [monitor addViewAttributes:@{@"string": @"value", @"integer": @1, @"boolean": @true}];
    [monitor removeViewAttributeForKey:@"key"];
    [monitor removeViewAttributesForKeys:@[@"string",@"integer",@"boolean"]];
    [monitor startViewWithKey:@"view" name:@"" attributes:@{}];
    [monitor stopViewWithKey:@"view" attributes:@{}];
    [monitor startViewWithKey:@"" name:nil attributes:@{}];
    [monitor stopViewWithKey:@"" attributes:@{}];
    [monitor addViewLoadingTimeWithOverwrite:YES];

    [monitor addErrorWithMessage:@"" stack:nil source:O2RUMErrorSourceCustom attributes:@{}];
    [monitor addErrorWithError:[NSError errorWithDomain:NSCocoaErrorDomain code:-100 userInfo:nil]
                        source:O2RUMErrorSourceNetwork attributes:@{}];

    [monitor startResourceWithResourceKey:@"" request:[NSURLRequest new] attributes:@{}];
    [monitor startResourceWithResourceKey:@"" url:[NSURL new] attributes:@{}];
    [monitor startResourceWithResourceKey:@"" httpMethod:O2RUMMethodGet urlString:@"" attributes:@{}];
    [monitor addResourceMetricsWithResourceKey:@"" metrics:[NSURLSessionTaskMetrics new] attributes:@{}];
    [monitor stopResourceWithResourceKey:@"" response:[NSURLResponse new] size:nil attributes:@{}];
    [monitor stopResourceWithResourceKey:@"" statusCode:nil kind:O2RUMResourceTypeOther size:nil attributes:@{}];
    [monitor stopResourceWithErrorWithResourceKey:@""
                                                   error:[NSError errorWithDomain:NSURLErrorDomain code:-99 userInfo:nil] response:nil attributes:@{}];
    [monitor stopResourceWithErrorWithResourceKey:@"" message:@"" response:nil attributes:@{}];
    [monitor startActionWithType:O2RUMActionTypeSwipe name:@"" attributes:@{}];
    [monitor stopActionWithType:O2RUMActionTypeSwipe name:nil attributes:@{}];
    [monitor addActionWithType:O2RUMActionTypeTap name:@"" attributes:@{}];
    [monitor addAttributeForKey:@"key" value:@"value"];
    [monitor removeAttributeForKey:@"key"];
    [monitor addAttributes:@{@"string": @"value", @"integer": @1, @"boolean": @true}];
    [monitor removeAttributesForKeys:@[@"string",@"integer",@"boolean"]];
    [monitor addFeatureFlagEvaluationWithName: @"name" value: @"value"];
    O2ProfilingOptions * options = [[O2ProfilingOptions alloc] initWithSampleRate: 100.0];
    [monitor startOperationWithName:@"test_flow" operationKey:@"operation_1" attributes:@{} options: options];
    [monitor succeedOperationWithName:@"test_flow" operationKey:@"operation_1" attributes:@{}];
    [monitor failOperationWithName:@"test_flow" operationKey:@"operation_1" reason:O2RUMFeatureOperationFailureReasonError attributes:@{}];

    [monitor _internal_sync_addError:[NSError errorWithDomain:NSCocoaErrorDomain code:-100 userInfo:nil]
                              source:O2RUMErrorSourceCustom attributes:@{}];

    [monitor setDebug:YES];
    [monitor setDebug:NO];
}

#pragma clang diagnostic pop

@end
