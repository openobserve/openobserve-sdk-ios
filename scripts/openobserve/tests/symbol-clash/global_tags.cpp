// Fixture for test-check-symbol-clash.sh: a C type with a bare global tag used as a std::vector
// element, so its template instantiations mangle identically in any object that declares the tag.
#include <cstdint>
#include <vector>

typedef struct stack_trace {
    uint32_t tid;
#ifdef WIDE_LAYOUT
    uint64_t cpu_time_nanos;
#endif
    uint64_t timestamp;
} stack_trace_t;

__attribute__((used)) static void sample_into_buffer(uint32_t tid) {
    static std::vector<stack_trace_t> buffer;
    stack_trace_t trace{};
    trace.tid = tid;
    buffer.push_back(trace);
    buffer.emplace_back(trace);
    buffer.clear();
}

__attribute__((used)) static void sample_ints() {
    static std::vector<int> ints;
    ints.push_back(1);
}
