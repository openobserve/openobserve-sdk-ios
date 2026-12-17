/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

import OpenObserveInternal

extension O2Thread: AnyMockable, RandomMockable {
    public static func mockAny() -> O2Thread {
        return .mockWith()
    }

    public static func mockRandom() -> O2Thread {
        return O2Thread(
            name: .mockRandom(),
            stack: .mockRandom(),
            crashed: .mockRandom(),
            state: .mockRandom()
        )
    }

    public static func mockWith(
        name: String = .mockAny(),
        stack: String = .mockAny(),
        crashed: Bool = .mockAny(),
        state: String? = .mockAny()
    ) -> O2Thread {
        return O2Thread(
            name: name,
            stack: stack,
            crashed: crashed,
            state: state
        )
    }
}
