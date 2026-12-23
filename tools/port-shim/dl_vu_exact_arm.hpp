// PHONE BUILD ONLY (force-included by D:\oasis-tools\android\port-probe-dl; the shared PC tree is NOT changed, so no PC stamp changes).
// Deadlocked's generated VU programs (generated\deadlocked\vu*.cpp) were generated for the PC's AVX2 "exact" path: they call
// vx_mul / vx_add / vx_sub / vx_madd / vx_msub and exact::RzScope / rn_interpret / rn_div / rn_rsqrt / rn_sqrt, which
// runtime\include\ps2\vu_ops.hpp defines only under __AVX2__ (lines 851-963). FFX's generated code does not use them.
//
// (2026-12-22) THE ARM64 (NEON) VERSION OF THAT PATH, the PC's method line for line (vu_ops.hpp 830-928, its comment says why the host's
// float unit gives the PS2's bits): the multiply and the add are ONE NEON instruction each, inside a scope that sets the float mode to
// round toward zero + flush to zero (FPCR RMode = 0b11, bits 23:22; FZ, bit 24: on AArch64 FZ also reads denormal INPUTS as zero, the
// PC's DAZ); a lane with exponent 255 or a saturated result sends the operation to the scalar reference (fp::mul / fp::add), as on the PC.
// WHY: the first version here did every lane with the scalar integer reference. Measured on his phone in DreadZone Station (simpleperf,
// 8 s, 2026-12-22 09:04): vx_add 20.0 % + vx_mul 14.3 % of the emulation thread, and the station ran at 41-46 pictures a second.
// PROOF OF THE BITS: D:\oasis-tools\android\vu-exact-arm (the PC's own tests\vu_exact_check.cpp built for the phone and run ON the phone:
// every exponent pair, then random pairs, against fp::).
#pragma once
#include "ps2/vu_ops.hpp"
#if !defined(__AVX2__) && defined(__aarch64__)
#include <arm_neon.h>
namespace ps2::vuops {
namespace exact {
inline constexpr std::uint64_t kRzMask = (3ull << 22) | (1ull << 24);   // RMode field and FZ
inline constexpr std::uint64_t kRzBits = (3ull << 22) | (1ull << 24);   // round toward zero, flush to zero
PS2_VU_INLINE std::uint64_t fpcr_get() { std::uint64_t v; asm volatile("mrs %0, fpcr" : "=r"(v)); return v; }
PS2_VU_INLINE void fpcr_set(std::uint64_t v) { asm volatile("msr fpcr, %0" : : "r"(v) : "memory"); }
inline constinit thread_local std::uint64_t g_outer_fpcr = 0;           // the mode the RZ scope found (the caller's); 0 = the AArch64 default
struct RzScope {
    std::uint64_t old, outer;
    PS2_VU_INLINE RzScope() : outer(g_outer_fpcr) { old = fpcr_get(); fpcr_set((old & ~kRzMask) | kRzBits); g_outer_fpcr = old; }
    PS2_VU_INLINE ~RzScope() { g_outer_fpcr = outer; fpcr_set(old); }
    RzScope(const RzScope &) = delete; RzScope &operator=(const RzScope &) = delete;
};
// back to the caller's mode for one call made from inside an RzScope
struct RnScope {
    std::uint64_t old;
    PS2_VU_INLINE RnScope() { old = fpcr_get(); fpcr_set(g_outer_fpcr); }
    PS2_VU_INLINE ~RnScope() { fpcr_set(old); }
    RnScope(const RnScope &) = delete; RnScope &operator=(const RnScope &) = delete;
};
// asm, as on the PC: the compiler must neither fold these at build time (in its own rounding mode) nor move them out of the scope
PS2_VU_INLINE float32x4_t hmul(float32x4_t a, float32x4_t b) { float32x4_t r; asm volatile("fmul %0.4s, %1.4s, %2.4s" : "=w"(r) : "w"(a), "w"(b)); return r; }
PS2_VU_INLINE float32x4_t hadd(float32x4_t a, float32x4_t b) { float32x4_t r; asm volatile("fadd %0.4s, %1.4s, %2.4s" : "=w"(r) : "w"(a), "w"(b)); return r; }
PS2_VU_INLINE uint32x4_t exp255(uint32x4_t x) { const uint32x4_t e = vdupq_n_u32(0x7F800000u); return vceqq_u32(vandq_u32(x, e), e); }
PS2_VU_INLINE uint32x4_t saturated(uint32x4_t r) { return vceqq_u32(vandq_u32(r, vdupq_n_u32(0x7FFFFFFFu)), vdupq_n_u32(0x7F7FFFFFu)); }
// the larger operand of an add, and the smaller one with the bits fp::add drops cleared (vu_ops.hpp add_operands)
PS2_VU_INLINE void add_operands(uint32x4_t a, uint32x4_t b, uint32x4_t &big, uint32x4_t &cut) {
    const uint32x4_t abs = vdupq_n_u32(0x7FFFFFFFu);
    const uint32x4_t b_bigger = vcgtq_u32(vandq_u32(b, abs), vandq_u32(a, abs));   // fp::add swaps only when |b| > |a|
    big = vbslq_u32(b_bigger, b, a);
    const uint32x4_t small = vbslq_u32(b_bigger, a, b);
    const int32x4_t diff = vsubq_s32(vreinterpretq_s32_u32(vshrq_n_u32(vandq_u32(big, abs), 23)), vreinterpretq_s32_u32(vshrq_n_u32(vandq_u32(small, abs), 23)));
    // diff - 1 mantissa bits dropped (none at diff 0 or 1); from diff 25 the whole smaller operand is gone. The NEON shift reads its
    // count as a signed BYTE, so the count is capped at 32 (the PC's shift gives 0 from 32 up; here 32 gives 0 too).
    const int32x4_t drop = vminq_s32(vmaxq_s32(vsubq_s32(diff, vdupq_n_s32(1)), vdupq_n_s32(0)), vdupq_n_s32(32));
    const uint32x4_t keep = vshlq_u32(vdupq_n_u32(0xFFFFFFFFu), drop);
    const uint32x4_t gone = vcgtq_s32(diff, vdupq_n_s32(24));
    cut = vandq_u32(small, vorrq_u32(vdupq_n_u32(0x80000000u), vbicq_u32(keep, gone)));
}
PS2_VU_INLINE void rn_interpret(int unit, std::uint32_t pc) {
    if (pc & 0x1000u) { vu::interpret(unit, pc); return; }   // a park request only stores integers: no mode switch (vu_ops.hpp 938)
    RnScope g; vu::interpret(unit, pc);
}
PS2_VU_INLINE void rn_div(Vu0Regs &v, std::uint32_t s, std::uint32_t t) { RnScope g; asm volatile("" : "+r"(s), "+r"(t)); vu::div(v, s, t); }
PS2_VU_INLINE void rn_rsqrt(Vu0Regs &v, std::uint32_t s, std::uint32_t t) { RnScope g; asm volatile("" : "+r"(s), "+r"(t)); vu::rsqrt(v, s, t); }
PS2_VU_INLINE void rn_sqrt(Vu0Regs &v, std::uint32_t t) { RnScope g; asm volatile("" : "+r"(t)); vu::sqrt(v, t); }
}  // namespace exact
__attribute__((noinline, cold)) inline v4u vx_slow_mul(v4u a, v4u b) { return v4u{fp::mul(a[0], b[0]), fp::mul(a[1], b[1]), fp::mul(a[2], b[2]), fp::mul(a[3], b[3])}; }
__attribute__((noinline, cold)) inline v4u vx_slow_add(v4u a, v4u b) { return v4u{fp::add(a[0], b[0]), fp::add(a[1], b[1]), fp::add(a[2], b[2]), fp::add(a[3], b[3])}; }
PS2_VU_INLINE v4u vx_mul(v4u a, v4u b) {
    const uint32x4_t p = vreinterpretq_u32_f32(exact::hmul(vreinterpretq_f32_u32((uint32x4_t)a), vreinterpretq_f32_u32((uint32x4_t)b)));
    const uint32x4_t bad = vorrq_u32(vorrq_u32(exact::exp255((uint32x4_t)a), exact::exp255((uint32x4_t)b)), exact::saturated(p));
    if (vmaxvq_u32(bad)) [[unlikely]] return vx_slow_mul(a, b);
    return (v4u)p;
}
PS2_VU_INLINE v4u vx_add(v4u a, v4u b) {
    uint32x4_t big, cut;
    exact::add_operands((uint32x4_t)a, (uint32x4_t)b, big, cut);
    const uint32x4_t s = vreinterpretq_u32_f32(exact::hadd(vreinterpretq_f32_u32(big), vreinterpretq_f32_u32(cut)));
    const uint32x4_t bad = vorrq_u32(vorrq_u32(exact::exp255((uint32x4_t)a), exact::exp255((uint32x4_t)b)), exact::saturated(s));
    if (vmaxvq_u32(bad)) [[unlikely]] return vx_slow_add(a, b);
    return (v4u)s;
}
PS2_VU_INLINE v4u vx_sub(v4u a, v4u b) { return vx_add(a, b ^ 0x80000000u); }
PS2_VU_INLINE v4u vx_madd(v4u acc, v4u a, v4u b) { return vx_add(acc, vx_mul(a, b)); }
PS2_VU_INLINE v4u vx_msub(v4u acc, v4u a, v4u b) { return vx_add(acc, vx_mul(a, b) ^ 0x80000000u); }
}  // namespace ps2::vuops
#endif
