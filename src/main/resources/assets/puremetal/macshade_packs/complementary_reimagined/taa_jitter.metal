#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/antialiasing/jitter.glsl

inline float2 comp_taa_jitter(float2 coord, float w, float2 invView, int frameMod8, int jitterLevel) {
    if (jitterLevel <= 0) return coord;
    constexpr float2 offsets[8] = {
        float2( 0.125, -0.375), float2(-0.125,  0.375),
        float2( 0.625,  0.125), float2( 0.375, -0.625),
        float2(-0.625,  0.625), float2(-0.875, -0.125),
        float2( 0.375, -0.875), float2( 0.875,  0.875)
    };
    float scale = (jitterLevel == 1) ? 0.125 : ((jitterLevel == 2) ? 0.33 : 1.0);
    return coord + offsets[frameMod8 & 7] * (w * invView * scale);
}
