/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveCore;
@import OpenObserveInternal;

@interface O2CrossPlatformExtension_apiTests : XCTestCase
@end

/*
 * Objc APIs smoke tests - only check if the interface is available to Objc.
 */
@implementation O2CrossPlatformExtension_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"

- (void)testDDContextSharingExtensionAPI {
    [O2CrossPlatformExtension subscribeToSharedContext:^(O2SharedContext * _Nullable context) {
        // Just check API availability in Objective-C
    }];

    [O2CrossPlatformExtension unsubscribeFromSharedContext];
}

#pragma clang diagnostic pop

@end
