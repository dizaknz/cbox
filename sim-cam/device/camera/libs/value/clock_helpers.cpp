#include "value/clock_helpers.h"

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#else
#include <chrono>
#endif

namespace camera {

uint64_t monotonic_ns() {
#ifdef _WIN32
    LARGE_INTEGER freq, counter;
    QueryPerformanceCounter(&counter);
    QueryPerformanceFrequency(&freq);
    return static_cast<uint64_t>(static_cast<double>(counter.QuadPart) / static_cast<double>(freq.QuadPart) * 1e9);
#else
    return std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch())
        .count();
#endif
}

int64_t wall_ms() {
    return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::system_clock::now().time_since_epoch())
        .count();
}

camera::v1::Clock make_clock(uint64_t mono_ns, int64_t wall_ms) {
    // FlatBuffers struct: constructed directly, no setters
    return camera::v1::Clock(mono_ns, wall_ms);
}

Timestamps now() { return {monotonic_ns(), wall_ms()}; }

} // namespace camera
