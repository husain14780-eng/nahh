#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/lighting/heldLighting.glsl

inline float comp_smooth_lightmap(float x) {
    return x * x * (3.0 - 2.0 * x);
}

inline float3 comp_held_lighting(
    float3 playerPos,
    float3 relativeEyePos,
    float heldLight1,
    float heldLight2,
    float3 heldCol1,
    float3 heldCol2,
    bool subtleMode
) {
    float3 p = playerPos + relativeEyePos;
    p.y += 0.7;
    float dist = length(p) * 1.33;

    float l1 = comp_smooth_lightmap(saturate(max(heldLight1 - dist, 0.0) * 0.065));
    float l2 = comp_smooth_lightmap(saturate(max(heldLight2 - dist, 0.0) * 0.065));

    float3 c1 = l1 * heldCol1;
    float3 c2 = l2 * heldCol2;
    float3 res = c1 * c1 + c2 * c2;
    if (subtleMode) res *= 0.065;
    return res;
}
