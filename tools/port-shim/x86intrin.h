// ANDROID PORT SHIM (2026-12-22). Two runtime files (lag.cpp, gs/gpu/r3d.cpp) include <x86intrin.h> only for
// __rdtsc(), the PC processor's tick counter, which they use as a cheap clock for their own profilers. An ARM phone
// has no such instruction, so here the same name returns the monotonic clock in nanoseconds. This file is on the
// include path of the ANDROID build only (CMAKE_CXX_FLAGS -I), so the PC build is not changed by a single byte.
#pragma once
#include <cstdint>
#include <time.h>
static inline std::uint64_t __rdtsc()
{
	timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts);
	return static_cast<std::uint64_t>(ts.tv_sec) * 1000000000ull + static_cast<std::uint64_t>(ts.tv_nsec);
}
