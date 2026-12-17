/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

import Foundation
import OpenObserveInternal
import OpenTelemetryApi

internal struct O2NoopGlobals {
    static let tracer = O2NoopTracer()
    static let span = O2NoopSpan()
    static let context = O2NoopSpanContext()
}

internal class O2NoopTracer: OTTracer, OpenTelemetryApi.Tracer {
    var activeSpan: OTSpan? = nil

    private func warn() {
        DD.logger.warn(
            """
            The `OpenObserveTracer.shared()` was called but `OpenObserveTracer` is not initialised. Configure the `OpenObserveTracer` before invoking the feature:
                OpenObserveTracer.initialize()
            See https://openobserve.ai/docs/tracing/setup_overview/setup/ios
            """
        )
    }

    func extract(reader: OTFormatReader) -> OTSpanContext? {
        warn()
        return O2NoopGlobals.context
    }

    func inject(spanContext: OTSpanContext, writer: OTFormatWriter) {
        warn()
    }

    func startSpan(operationName: String, references: [OTReference]?, tags: [String: Encodable]?, startTime: Date?) -> OTSpan {
        warn()
        return O2NoopGlobals.span
    }

    func startRootSpan(operationName: String, tags: [String: Encodable]?, startTime: Date?) -> OTSpan {
        warn()
        return O2NoopGlobals.span
    }

    func startRootSpan(operationName: String, tags: [String: any Encodable]?, startTime: Date?, customSampleRate: SampleRate?) -> any OTSpan {
        warn()
        return O2NoopGlobals.span
    }

    // MARK: - Open Telemetry

    func spanBuilder(spanName: String) -> OpenTelemetryApi.SpanBuilder {
        warn()
        return NOPOTelSpanBuilder()
    }
}

internal struct O2NoopSpan: OTSpan {
    var context: OTSpanContext { O2NoopGlobals.context }
    func tracer() -> OTTracer { O2NoopGlobals.tracer }
    func setOperationName(_ operationName: String) {}
    func finish(at time: Date) {}
    func log(fields: [String: Encodable], timestamp: Date) {}
    func baggageItem(withKey key: String) -> String? { nil }
    func setBaggageItem(key: String, value: String) {}
    func setTag(key: String, value: Encodable) {}
    @discardableResult
    func setActive() -> OTSpan { self }
}

internal struct O2NoopSpanContext: OTSpanContext {
    func forEachBaggageItem(callback: (String, String) -> Bool) {}
}
