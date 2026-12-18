#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/reflections.glsl

inline float comp_schlick_fresnel(float NdotV, float f0) {
    float x = saturate(1.0 - max(NdotV, 0.0));
    float x2 = x * x;
    return f0 + (1.0 - f0) * (x2 * x2 * x);
}

inline float3 comp_blend_reflection(float3 baseColor, float3 reflColor, float fresnel, float reflectivity, float smoothness) {
    float w = saturate(fresnel * reflectivity * smoothness);
    return mix(baseColor, reflColor, w);
}
