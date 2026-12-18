#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/materials/specificMaterials/translucents/water.glsl
inline float3 cr_water_color_prep(float3 biomeTint, float3 texColor, float waterStyle) {
    float3 glColorM = waterStyle >= 2.0
        ? sqrt(max(float3(biomeTint.r, max(biomeTint.g, waterStyle >= 3.0 ? 0.39 : biomeTint.g), biomeTint.b), float3(0.0))) * float3(1.0, 0.85, 0.8)
        : float3(0.43, 0.6, 0.8);
    return waterStyle < 3.0 ? (texColor * texColor) * glColorM : 0.375 * glColorM;
}

inline float2 cr_water_coord(float3 worldPos, float timeSec, float speedMult) {
    float rawWind = timeSec * speedMult * 0.018;
    float2 wind = float2(0.0, -rawWind) * 2.5;
    float2 wp = 0.032 * (worldPos.xz + worldPos.y * 2.0) * 2.5;
    return wp + wind;
}

inline float cr_water_fresnel(float ndv) {
    float f = 1.0 - saturate(ndv);
    float f2 = f * f;
    return 0.02 + 0.98 * (f2 * f2 * f);
}
