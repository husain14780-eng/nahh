#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/reflectionBackground.glsl

inline float3 comp_reflection_background_mix(
    float3 skyReflection,
    float3 atmColorMult,
    float moonPhaseInfluence,
    float skyLightFactor,
    float ggxSpec,
    float3 highlightColor,
    float3 shadowMult,
    float highlightMult,
    float invRainFactor
) {
    float3 sky = skyReflection * atmColorMult * moonPhaseInfluence * skyLightFactor;
    return sky + ggxSpec * highlightColor * shadowMult * highlightMult * invRainFactor;
}
