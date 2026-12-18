#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/lighting/mainLighting.glsl (core diffuse + subsurface)

inline float3 comp_main_lighting(
    float3 albedo,
    float3 sunLightColor,
    float3 ambientColor,
    float3 blockLightColor,
    float3 shadowMult,
    float NdotL,
    float skyLight,
    float blockLight,
    float ao,
    float subsurfaceAmount
) {
    float directTerm = max(NdotL, 0.0);
    float sss = subsurfaceAmount * max(-NdotL * 0.5 + 0.5, 0.0) * skyLight;
    float3 direct = sunLightColor * shadowMult * (directTerm + sss);
    float3 ambient = ambientColor * skyLight * ao;
    float3 block = blockLightColor * (blockLight * blockLight);
    return albedo * (direct + ambient + block);
}
