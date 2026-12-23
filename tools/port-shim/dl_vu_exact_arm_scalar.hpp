// PHONE BUILD ONLY (force-included by D:\oasis-tools\android\port-probe-dl; the shared PC tree is NOT changed, so no PC stamp changes).
// Deadlocked's generated VU programs (generated\deadlocked\vu1_*.cpp) were generated for the PC's AVX2 "exact" path: they call
// vx_mul / vx_add / vx_sub / vx_madd / vx_msub and exact::RzScope / rn_interpret / rn_div / rn_rsqrt / rn_sqrt, which
// runtime\include\ps2\vu_ops.hpp defines only under __AVX2__ (lines 851-963). FFX's generated code does not use them.
// Here they are for a CPU without AVX2 by the runtime's OWN reference arithmetic: fp::mul and fp::add, the very functions the AVX2
// path falls back to (vx_slow_mul / vx_slow_add) and is checked against (tests\vu_exact_check.cpp). So the results are the same
// bits; it is slower than the PC's path (speed on the phone: to be measured, not assumed).
// The scopes switch the x86 float mode (MXCSR) for the fast path; the reference arithmetic needs no mode, so they do nothing here.
#pragma once
#include "ps2/vu_ops.hpp"
#if !defined(__AVX2__)
namespace ps2::vuops {
namespace exact {
struct RzScope { RzScope() {} ~RzScope() {} RzScope(const RzScope &) = delete; RzScope &operator=(const RzScope &) = delete; };
struct RnScope { RnScope() {} ~RnScope() {} RnScope(const RnScope &) = delete; RnScope &operator=(const RnScope &) = delete; };
inline void rn_interpret(int unit, std::uint32_t pc) { vu::interpret(unit, pc); }
inline void rn_div(Vu0Regs &v, std::uint32_t s, std::uint32_t t) { vu::div(v, s, t); }
inline void rn_rsqrt(Vu0Regs &v, std::uint32_t s, std::uint32_t t) { vu::rsqrt(v, s, t); }
inline void rn_sqrt(Vu0Regs &v, std::uint32_t t) { vu::sqrt(v, t); }
}  // namespace exact
inline v4u vx_mul(v4u a, v4u b) { return v4u{fp::mul(a[0], b[0]), fp::mul(a[1], b[1]), fp::mul(a[2], b[2]), fp::mul(a[3], b[3])}; }
inline v4u vx_add(v4u a, v4u b) { return v4u{fp::add(a[0], b[0]), fp::add(a[1], b[1]), fp::add(a[2], b[2]), fp::add(a[3], b[3])}; }
inline v4u vx_sub(v4u a, v4u b) { return vx_add(a, b ^ 0x80000000u); }
inline v4u vx_madd(v4u acc, v4u a, v4u b) { return vx_add(acc, vx_mul(a, b)); }
inline v4u vx_msub(v4u acc, v4u a, v4u b) { return vx_add(acc, vx_mul(a, b) ^ 0x80000000u); }
}  // namespace ps2::vuops
#endif
