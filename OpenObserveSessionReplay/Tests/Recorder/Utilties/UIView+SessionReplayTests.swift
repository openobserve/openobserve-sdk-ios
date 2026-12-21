/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

#if os(iOS)
import XCTest
import UIKit
import OpenObserveInternal
import TestUtilities
@testable import OpenObserveSessionReplay

class UIViewSessionReplayTests: XCTestCase {
    func testUsesDarkMode() {
        guard #available(iOS 13.0, *) else {
            XCTAssertFalse(UIView().o2.usesDarkMode) // always false prior to iOS 13.x
            return
        }
        class MockView: NSObject, O2Extended, UITraitEnvironment {
            var traitCollection: UITraitCollection = .init(userInterfaceStyle: .unspecified)
            func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {}
        }

        // Given
        let lightView = MockView()
        let darkView = MockView()

        // When
        lightView.traitCollection = .init(userInterfaceStyle: [.light, .unspecified].randomElement()!)
        darkView.traitCollection = .init(userInterfaceStyle: .dark)

        // Then
        XCTAssertFalse(lightView.o2.usesDarkMode)
        XCTAssertTrue(darkView.o2.usesDarkMode)
    }

    // swiftlint:disable opening_brace
    func testIsSensitiveText() {
       class Mock: NSObject, O2Extended, UITextInputTraits {
            var isSecureTextEntry = false
            var textContentType: UITextContentType! = nil // swiftlint:disable:this implicitly_unwrapped_optional
        }

        // Given
        let sensitiveTextMock = Mock()
        let nonSensitiveTextMock = Mock()
        let nonSensitiveContentTypes = UITextContentType.allCases.subtracting(Mock.o2.sensitiveTypes)

        // When
        oneOrMoreOf([
            { sensitiveTextMock.isSecureTextEntry = true },
            { sensitiveTextMock.textContentType = Mock.o2.sensitiveTypes.randomElement() },
        ])
        oneOrMoreOf([
            { nonSensitiveTextMock.isSecureTextEntry = false },
            { nonSensitiveTextMock.textContentType = nil },
            { nonSensitiveTextMock.textContentType = nonSensitiveContentTypes.randomElement() },
        ])

        // Then
        XCTAssertTrue(sensitiveTextMock.o2.isSensitiveText)
        XCTAssertFalse(nonSensitiveTextMock.o2.isSensitiveText)
    }
    // swiftlint:enable opening_brace
}
#endif
