#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/coatedTextures.glsl

inline float3 comp_coat_textures(
    float3 color,
    float2 midCoordPos,
    float2 absMidCoordPos,
    float2 atlasSize,
    float3 worldPos,
    float noiseFactor,
    float coatedMult,
    float mipLevel,
    bool tileRandom,
    texture2d<float> noiseTex,
    sampler linWrap
) {
    constexpr float packSize = 64.0;
    float2 offsetR = max(absMidCoordPos.x, absMidCoordPos.y) * float2(atlasSize.y / max(atlasSize.x, 1.0), 1.0);
    float2 nc = floor(midCoordPos * 0.5 * packSize / max(offsetR, float2(1e-5))) / (packSize * 3.0);
    if (tileRandom) {
        float3 fw = floor(worldPos + 0.001);
        nc += 0.84 * (fw.xz + fw.y);
    }

    float n = noiseTex.sample(linWrap, nc, level(0.0)).r + 0.6;
    float brightness = dot(color, color) * 0.3;
    float f = noiseFactor * (coatedMult * 0.0027) * max(1.0 - brightness, 0.0) * max(1.0 - mipLevel * 0.25, 0.0);
    return color * pow(max(n, 1e-4), f);
}
