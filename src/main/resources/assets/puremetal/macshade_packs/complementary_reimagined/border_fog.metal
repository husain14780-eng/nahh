#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/fog/mainFog.glsl (Border + Cave fog)

inline float4 comp_border_fog(
    float4 color,
    float3 fogColor,
    float lPos,
    float renderDistance,
    float netherViewLimit,
    bool isOverworld,
    bool isNether,
    thread float& outSkyFade
) {
    float fog = 0.0;
    if (isOverworld) {
        float r = lPos / max(renderDistance, 1.0);
        float r2 = r * r; float r4 = r2 * r2; float r8 = r4 * r4;
        fog = 1.0 - exp(-3.0 * r8);
    } else if (isNether) {
        float farM = min(renderDistance, netherViewLimit);
        fog = mix(lPos / max(farM, 1.0), saturate(lPos / max(min(farM, 256.0), 1.0)), 0.5);
    } else {
        float r = lPos / max(renderDistance, 1.0);
        float r2 = r * r; float r4 = r2 * r2;
        fog = 1.0 - exp(-3.0 * r4);
    }

    fog = saturate(fog);
    outSkyFade = fog;
    return mix(color, float4(fogColor, 0.0), fog);
}

inline float4 comp_cave_fog(float4 color, float3 caveFogColor, float caveFactor, float lViewPos) {
    float fog = caveFactor * (0.9 - 0.9 * exp(-lViewPos * 0.015));
    return mix(color, float4(caveFogColor, 0.0), saturate(fog));
}
