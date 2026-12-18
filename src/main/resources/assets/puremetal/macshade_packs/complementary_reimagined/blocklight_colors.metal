#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/colors/blocklightColors.glsl (FP16-friendly)
inline float3 cr_add_special_light_detail(float3 light, float3 albedo, float emission) {
    float3 lightM = max(light, float3(0.0));
    float luma = dot(lightM, float3(0.2126, 0.7152, 0.0722));
    lightM *= (1.0 / (0.2 + 0.8 * luma)) * (0.22 / (1.0 + emission));
    float3 d = lightM / (albedo + 0.1);
    return light * 0.9 + d * d;
}

inline float4 cr_special_blocklight_color(int mat, bool isEnd) {
    constexpr float3 fireBase = float3(2.25, 0.83, 0.27) * 3.7;
    constexpr float3 lavaCol = float3(3.25, 0.9, 0.2) * 3.9;
    constexpr float3 portalCol = float3(1.8, 0.4, 2.2) * 0.8;
    constexpr float3 redstoneCol = float3(4.0, 0.1, 0.1);
    constexpr float4 soulFire = float4(float3(0.3, 2.0, 2.2), 0.3);
    if (mat == 2) return float4(fireBase * 0.9, 0.0);           // Torch
    if (mat == 3) return float4((isEnd ? float3(1.25, 0.5, 1.25) : float3(1.0)) * 4.0, 0.0); // End Rod
    if (mat == 5) return float4(lavaCol, 0.0);                  // Lava
    if (mat == 6) return float4(portalCol, 0.0);                // Nether Portal
    if (mat == 7) return float4(redstoneCol, 0.0);              // Redstone
    if (mat == 8) return soulFire;                              // Soul Fire
    return float4(0.1775, 0.104, 0.077, 0.0);
}
