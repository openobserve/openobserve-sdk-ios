/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

#import <XCTest/XCTest.h>

#if TARGET_OS_IOS

@import OpenObserveSessionReplay;

@interface O2SessionReplay_apiTests : XCTestCase
@end

@implementation O2SessionReplay_apiTests

// MARK: Configuration

- (void)testConfigurationWithNewApi {
    O2SessionReplayConfiguration *configuration = [[O2SessionReplayConfiguration alloc] initWithReplaySampleRate:100
                                                                                        textAndInputPrivacyLevel:O2TextAndInputPrivacyLevelMaskAll
                                                                                               imagePrivacyLevel:O2ImagePrivacyLevelMaskNone
                                                                                               touchPrivacyLevel:O2TouchPrivacyLevelShow
                                                                                                    featureFlags:nil];
    configuration.customEndpoint = [NSURL new];

    configuration.textAndInputPrivacyLevel = O2TextAndInputPrivacyLevelMaskSensitiveInputs;
    configuration.imagePrivacyLevel = O2ImagePrivacyLevelMaskAll;
    configuration.touchPrivacyLevel = O2TouchPrivacyLevelHide;

    [O2SessionReplay enableWith:configuration];
}

- (void)testStartAndStopRecording {
    [O2SessionReplay startRecording];
    [O2SessionReplay stopRecording];
}

- (void)testStartRecordingImmediately {
    O2SessionReplayConfiguration *configuration = [[O2SessionReplayConfiguration alloc] initWithReplaySampleRate:100
                                                                                        textAndInputPrivacyLevel:O2TextAndInputPrivacyLevelMaskAll
                                                                                               imagePrivacyLevel:O2ImagePrivacyLevelMaskAll
                                                                                               touchPrivacyLevel:O2TouchPrivacyLevelHide
                                                                                                    featureFlags:nil];

    configuration.startRecordingImmediately = false;

    XCTAssertFalse(configuration.startRecordingImmediately);
}

// MARK: Privacy Overrides
- (void)testSettingAndGettingOverrides {
    // Given
    UIView *view = [[UIView alloc] init];

    // When
    view.ooSessionReplayPrivacyOverrides.textAndInputPrivacy = O2TextAndInputPrivacyLevelOverrideMaskAll;
    view.ooSessionReplayPrivacyOverrides.imagePrivacy = O2ImagePrivacyLevelOverrideMaskAll;
    view.ooSessionReplayPrivacyOverrides.touchPrivacy = O2TouchPrivacyLevelOverrideHide;
    view.ooSessionReplayPrivacyOverrides.hide = @YES;

    // Then
    XCTAssertEqual(view.ooSessionReplayPrivacyOverrides.textAndInputPrivacy, O2TextAndInputPrivacyLevelOverrideMaskAll);
    XCTAssertEqual(view.ooSessionReplayPrivacyOverrides.imagePrivacy, O2ImagePrivacyLevelOverrideMaskAll);
    XCTAssertEqual(view.ooSessionReplayPrivacyOverrides.touchPrivacy, O2TouchPrivacyLevelOverrideHide);
    XCTAssertTrue(view.ooSessionReplayPrivacyOverrides.hide.boolValue);
}

- (void)testClearingOverride {
    // Given
    UIView *view = [[UIView alloc] init];

    // Set initial values
    view.ooSessionReplayPrivacyOverrides.textAndInputPrivacy = O2TextAndInputPrivacyLevelOverrideMaskAll;
    view.ooSessionReplayPrivacyOverrides.imagePrivacy = O2ImagePrivacyLevelOverrideMaskAll;
    view.ooSessionReplayPrivacyOverrides.touchPrivacy = O2TouchPrivacyLevelOverrideHide;
    view.ooSessionReplayPrivacyOverrides.hide = @YES;

    // When
    view.ooSessionReplayPrivacyOverrides.textAndInputPrivacy = O2TextAndInputPrivacyLevelOverrideNone;
    view.ooSessionReplayPrivacyOverrides.imagePrivacy = O2ImagePrivacyLevelOverrideNone;
    view.ooSessionReplayPrivacyOverrides.touchPrivacy = O2TouchPrivacyLevelOverrideNone;
    view.ooSessionReplayPrivacyOverrides.hide = nil;

    // Then
    XCTAssertEqual(view.ooSessionReplayPrivacyOverrides.textAndInputPrivacy, O2TextAndInputPrivacyLevelOverrideNone);
    XCTAssertEqual(view.ooSessionReplayPrivacyOverrides.imagePrivacy, O2ImagePrivacyLevelOverrideNone);
    XCTAssertEqual(view.ooSessionReplayPrivacyOverrides.touchPrivacy, O2TouchPrivacyLevelOverrideNone);
    XCTAssertNil(view.ooSessionReplayPrivacyOverrides.hide);
}
@end

#endif
