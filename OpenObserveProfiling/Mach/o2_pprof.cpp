/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

#include "o2_pprof.h"

#if defined(__APPLE__) && !TARGET_OS_WATCH

#include "profile.h"
#include "profile_pprof_packer.h"

// C interface implementation
extern "C" {

o2_pprof_t* o2_pprof_create(uint64_t sampling_interval_ns) {
    try {
        auto* profiler = new o2::profiler::profile(sampling_interval_ns);
        return reinterpret_cast<o2_pprof_t*>(profiler);
    } catch (...) {
        return nullptr;
    }
}

void o2_pprof_destroy(o2_pprof_t* profile) {
    if (profile) {
        delete reinterpret_cast<o2::profiler::profile*>(profile);
    }
}

void o2_pprof_add_samples(o2_pprof_t* profile, const o2_stack_trace_t* traces, size_t count) {
    if (profile && traces && count > 0) {
        reinterpret_cast<o2::profiler::profile*>(profile)->add_samples(traces, count);
    }
}

size_t o2_pprof_serialize(o2_pprof_t* profile, uint8_t** data) {
    if (!profile || !data) return 0;
    return o2::profiler::profile_pprof_pack(*reinterpret_cast<o2::profiler::profile*>(profile), data);
}

void o2_pprof_free_serialized_data(uint8_t* data) {
    if (data) free(data);
}

void o2_pprof_callback(const o2_stack_trace_t* traces, size_t count, void* ctx) {
    o2_pprof_t* profile = static_cast<o2_pprof_t*>(ctx);
    if (profile && traces && count > 0) {
        o2_pprof_add_samples(profile, traces, count);
    }
}

double o2_pprof_get_start_timestamp_s(o2_pprof_t* profile) {
    if (!profile) return 0.0;
    int64_t timestamp = reinterpret_cast<o2::profiler::profile*>(profile)->start_timestamp();
    return static_cast<double>(timestamp) / 1e9; // to seconds
}

double o2_pprof_get_end_timestamp_s(o2_pprof_t* profile) {
    if (!profile) return 0.0;
    int64_t timestamp = reinterpret_cast<o2::profiler::profile*>(profile)->end_timestamp();
    return static_cast<double>(timestamp) / 1e9; // to seconds
}

} // extern "C"

#endif // __APPLE__ && !TARGET_OS_WATCH
