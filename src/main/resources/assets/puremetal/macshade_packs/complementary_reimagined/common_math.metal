#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/common.glsl (core math helpers)

inline float comp_pow2(float x) { return x * x; }
inline float2 comp_pow2(float2 x) { return x * x; }
inline float3 comp_pow2(float3 x) { return x * x; }

inline float comp_pow1_5(float x) { return x * sqrt(max(x, 0.0)); }
inline float comp_min1(float x) { return min(x, 1.0); }
inline float comp_max0(float x) { return max(x, 0.0); }
inline float comp_clamp01(float x) { return clamp(x, 0.0, 1.0); }
inline float comp_sqrt1(float x) { return sqrt(max(x, 0.0)); }
inline float comp_sqrt2(float x) { return sqrt(max(x, 0.0)); }
inline float comp_sqrt3(float x) { return pow(max(x, 0.0), 0.33333334); }
inline float comp_smoothstep1(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * (3.0 - 2.0 * x);
}
inline float comp_luminance(float3 c) {
    return dot(c, float3(0.2126, 0.7152, 0.0722));
}
