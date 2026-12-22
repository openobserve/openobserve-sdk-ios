// Fixture for test-check-symbol-clash.sh: the same code as global_tags.cpp with the o2_ prefixed tag.
#include <cstdint>
#include <vector>

typedef struct o2_stack_trace {
    uint32_t tid;
    uint64_t timestamp;
} o2_stack_trace_t;

__attribute__((used)) static void sample_into_buffer(uint32_t tid) {
    static std::vector<o2_stack_trace_t> buffer;
    o2_stack_trace_t trace{};
    trace.tid = tid;
    buffer.push_back(trace);
    buffer.emplace_back(trace);
    buffer.clear();
}

__attribute__((used)) static void sample_ints() {
    static std::vector<int> ints;
    ints.push_back(1);
}
