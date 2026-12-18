#include <metal_stdlib>
using namespace metal;

inline float3 pm_chromatic_aberration(
    texture2d<float, access::sample> sceneTex,
    sampler smp,
    float2 uv,
    float strength
) {
    float2 centered = uv - 0.5;
    float distSq = dot(centered, centered);
    float2 offset = centered * distSq * strength;

    float r = sceneTex.sample(smp, clamp(uv + offset, 0.001, 0.999)).r;
    float g = sceneTex.sample(smp, uv).g;
    float b = sceneTex.sample(smp, clamp(uv - offset, 0.001, 0.999)).b;
    return float3(r, g, b);
}
