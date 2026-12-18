#include <metal_stdlib>
using namespace metal;

inline float3 pm_apply_vignette(float3 color, float2 uv, float strength, float underwaterFactor) {
    float2 d = uv - 0.5;
    float vig = 1.0 - saturate(dot(d, d) * (1.6 + underwaterFactor * 0.9) * strength);
    vig = mix(1.0, smoothstep(0.0, 1.0, vig), strength);
    return color * vig;
}
