/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * Copyright 2026-Present OpenObserve, Inc.
 */

#if os(iOS)
import ObjectiveC
import QuartzCore
import XCTest

/// Wraps `CALayer.display` with raw runtime calls, the way another SDK's own swizzler would.
/// It deliberately avoids `MethodSwizzler`, whose registry would unswizzle it correctly.
final class ForeignDisplayWrapper {
    private final class Counter {
        var value = 0
    }

    private let method: Method
    private let previous: IMP
    private let installed: IMP
    private let counter = Counter()

    var callCount: Int { counter.value }

    /// Whether the wrapper is still the implementation of `CALayer.display`.
    var isInstalled: Bool { method_getImplementation(method) == installed }

    init() throws {
        let method = try XCTUnwrap(class_getInstanceMethod(CALayer.self, #selector(CALayer.display)))
        let previous = method_getImplementation(method)
        let counter = self.counter
        let block: @convention(block) (CALayer) -> Void = { layer in
            counter.value += 1
            typealias Display = @convention(c) (CALayer, Selector) -> Void
            unsafeBitCast(previous, to: Display.self)(layer, #selector(CALayer.display))
        }
        self.method = method
        self.previous = previous
        self.installed = imp_implementationWithBlock(block)
        method_setImplementation(method, installed)
    }

    func remove() {
        if isInstalled {
            method_setImplementation(method, previous)
        }
        imp_removeBlock(installed)
    }
}
#endif
