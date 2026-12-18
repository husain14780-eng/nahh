#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/lighting/shadowSampling.glsl

inline float3 comp_shadow_distort(float3 shadowPos, float shadowMapBias) {
    float distb = length(shadowPos.xy);
    float distort = distb * shadowMapBias + (1.0 - shadowMapBias);
    shadowPos.xy /= max(distort, 1e-4);
    shadowPos.z *= 0.2;
    return shadowPos * 0.5 + 0.5;
}

inline float comp_shadow_ign(float2 fragCoord, int frameCounter) {
    float n = 52.9829189 * fract(0.06711056 * fragCoord.x + 0.00583715 * fragCoord.y);
    return fract(n + 1.61803398875 * fmod(float(frameCounter), 3600.0));
}

inline float2 comp_shadow_offset_dist(float x, int samples) {
    float n = fract(x * 2.427) * 3.1415;
    return float2(cos(n), sin(n)) * (1.4 * x / float(max(samples, 1)));
}

inline float3 comp_sample_shadow_pair(
    float3 shadowPos,
    depth2d<float> shadowTex0,
    depth2d<float> shadowTex1,
    texture2d<float> shadowColor0,
    sampler shadowCmp,
    sampler linClamp,
    float colorMult,
    float colorPow
) {
    float s0 = shadowTex0.sample_compare(shadowCmp, shadowPos.xy, shadowPos.z);
    float3 col = float3(0.0);
    if (s0 < 1.0) {
        float s1 = shadowTex1.sample_compare(shadowCmp, shadowPos.xy, shadowPos.z);
        if (s1 * 0.9999 > s0) {
            col = shadowColor0.sample(linClamp, shadowPos.xy).rgb * s1 * colorMult;
            col = pow(max(col, float3(0.0)), float3(colorPow));
        }
    }
    return col * (1.0 - s0) + s0;
}
