/*
 * Unless explicitly stated otherwise all files in this repository are licensed under the Apache License Version 2.0.
 * This product includes software developed at Datadog (https://www.datadoghq.com/).
 * Copyright 2019-Present Datadog, Inc.
 */

#include "mach_profiler.h"
#include "mach_sampling_profiler.h"

#if defined(__APPLE__) && !TARGET_OS_WATCH

extern "C" {

/**
 * Creates a profiler instance.
 * Uses fixed intervals for consistent sampling behavior.
 */
profiler_t* o2_profiler_create(
    const o2_sampling_config_t* config,
    o2_stack_trace_callback_t callback,
    void* ctx) {
    if (!callback) return nullptr;

    return reinterpret_cast<profiler_t*>(
        new o2::profiler::mach_sampling_profiler(config, callback, ctx)
    );
}

/**
 * Destroys a profiler instance.
 */
void o2_profiler_destroy(profiler_t* profiler) {
    if (!profiler) return;
    delete reinterpret_cast<o2::profiler::mach_sampling_profiler*>(profiler);
}

/**
 * Starts profiling.
 */
int o2_profiler_start(profiler_t* profiler) {
    if (!profiler) return 0;
    o2::profiler::mach_sampling_profiler* prof = reinterpret_cast<o2::profiler::mach_sampling_profiler*>(profiler);
    return prof->start_sampling() ? 1 : 0;
}

/**
 * Stops profiling.
 */
void o2_profiler_stop(profiler_t* profiler) {
    if (!profiler) return;
    o2::profiler::mach_sampling_profiler* prof = reinterpret_cast<o2::profiler::mach_sampling_profiler*>(profiler);
    prof->stop_sampling();
}

/**
 * Checks if profiling is currently running.
 */
int o2_profiler_is_running(const profiler_t* profiler) {
    if (!profiler) return 0;
    const o2::profiler::mach_sampling_profiler* prof = reinterpret_cast<const o2::profiler::mach_sampling_profiler*>(profiler);
    return prof->running ? 1 : 0;
}

} // extern "C"

#endif // __APPLE__ && !TARGET_OS_WATCH
