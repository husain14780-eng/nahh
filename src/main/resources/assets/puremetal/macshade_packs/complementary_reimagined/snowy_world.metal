#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/snowyWorld.glsl

inline void comp_snowy_world(
    thread float4& color,
    thread float& smoothnessG,
    thread float& highlightMult,
    thread float& smoothnessD,
    thread float& emission,
    float3 worldPos,
    float2 lmCoord,
    float snowFactor,
    float snowMinNdotU,
    float NdotU,
    int subsurfaceMode,
    texture2d<float> noiseTex,
    sampler linWrap
) {
    float sf = snowFactor * 1000.0 * max(NdotU - 0.9, snowMinNdotU)
             * max(lmCoord.y - 0.9, 0.0) * (0.9 - clamp(lmCoord.x, 0.8, 0.9));
    if (sf <= 0.0001) return;
    sf = saturate(sf);

    constexpr float packSize = 16.0;
    float2 nc = floor(packSize * worldPos.xz + 0.001) / packSize
              + floor(packSize * worldPos.y + 0.001) / packSize;
    float n = dot(float2(0.25, 0.75), noiseTex.sample(linWrap, nc * 0.45, level(0.0)).rg);
    float3 snowColor = mix(float3(0.65, 0.8, 0.85), float3(1.0), n * 0.75 + 0.125);

    color.rgb = mix(color.rgb, snowColor + color.rgb * emission * 0.2, sf);
    smoothnessG = mix(smoothnessG, 0.25 + 0.25 * n, sf);
    highlightMult = mix(highlightMult, 2.0 - float(subsurfaceMode) * 0.666, sf);
    smoothnessD = mix(smoothnessD, 0.0, sf);
    emission *= (1.0 - sf * 0.85);
}
