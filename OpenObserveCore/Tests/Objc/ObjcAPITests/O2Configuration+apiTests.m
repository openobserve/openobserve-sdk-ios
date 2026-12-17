/*
* Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
* This product includes software developed at Datadog (https://www.datadoghq.com/).
* Copyright 2019-Present Datadog, Inc.
*/

#import <XCTest/XCTest.h>
@import OpenObserveCore;
@import OpenObserveCrashReporting;

// MARK: - O2DataEncryption

@interface CustomDDDataEncryption: NSObject <O2DataEncryption>
@end

@implementation CustomDDDataEncryption

- (NSData * _Nullable)decryptWithData:(NSData * _Nonnull)data error:(NSError * _Nullable __autoreleasing * _Nullable)error {
    return data;
}

- (NSData * _Nullable)encryptWithData:(NSData * _Nonnull)data error:(NSError * _Nullable __autoreleasing * _Nullable)error {
    return data;
}

@end

// MARK: - Tests

@interface O2Configuration_apiTests : XCTestCase
@end

/*
 * Objc APIs smoke tests - only check if the interface is available to Objc.
 */
@implementation O2Configuration_apiTests

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-value"

- (void)testDDSiteAPI {
    [O2Site eu1];
    [O2Site us1];
    [O2Site us1];
    [O2Site us1_fed];
    [O2Site us2_fed];
    [O2Site us3];
    [O2Site us5];
}

- (void)testDDBatchSizeAPI {
    O2BatchSizeSmall; O2BatchSizeMedium; O2BatchSizeLarge;
}

- (void)testDDUploadFrequencyAPI {
    O2UploadFrequencyRare; O2UploadFrequencyAverage; O2UploadFrequencyFrequent;
}

- (void)testDDConfigurationBuilderAPI {
    O2Configuration *configuration = [[O2Configuration alloc] initWithClientToken:@"abc" env:@"def"];

    configuration.site = [O2Site us1];
    configuration.service = @"";
    configuration.bundle = [NSBundle mainBundle];
    configuration.batchSize = O2BatchSizeMedium;
    configuration.uploadFrequency = O2UploadFrequencyAverage;
    configuration.additionalConfiguration = @{@"additional": @"config"};
    [configuration setEncryption:[CustomDDDataEncryption new]];
    configuration.backgroundTasksEnabled = true;
}

- (void)testOpenObserveCrashReporterAPI {
    [O2CrashReporter enable];
}

#pragma clang diagnostic pop

@end
