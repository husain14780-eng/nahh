#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/generatedNormals.glsl

inline float comp_gn_diff(float origLen, float2 coord, texture2d<float> albedoTex, sampler linClamp, float threshold, float clampVal) {
    float nearLen = length(albedoTex.sample(linClamp, coord).rgb);
    float dif = origLen - nearLen;
    dif = (dif > 0.0) ? max(dif - threshold, 0.0) : min(dif + threshold, 0.0);
    return clamp(dif, -clampVal, clampVal);
}

inline float3 comp_generated_normals(
    float3 normal,
    float3 albedo,
    float2 texCoord,
    float2 midCoordPos,
    float2 absMidCoordPos,
    float2 atlasSize,
    float normalMult,
    float genRes,
    texture2d<float> albedoTex,
    sampler linClamp
) {
    constexpr float threshold = 0.05;
    constexpr float clampVal  = 0.2;

    float origLen = length(albedo);
    float2 abs2 = absMidCoordPos * 2.0;
    float2 origOff = max(abs2.x, abs2.y) * float2(atlasSize.y / max(atlasSize.x, 1.0), 1.0) / max(genRes, 1.0);
    float2 off = max(origOff, fwidth(texCoord));

    float2 mid = texCoord - midCoordPos;
    float2 maxC = mid + absMidCoordPos;
    float2 minC = mid - absMidCoordPos;

    float3 nmap = float3(0.0, 0.0, 1.0);
    if (texCoord.y + off.y < maxC.y) nmap.y += comp_gn_diff(origLen, texCoord + float2(0.0,  off.y), albedoTex, linClamp, threshold, clampVal);
    if (texCoord.x + off.x < maxC.x) nmap.x += comp_gn_diff(origLen, texCoord + float2( off.x, 0.0), albedoTex, linClamp, threshold, clampVal);
    if (texCoord.y - off.y > minC.y) nmap.y -= comp_gn_diff(origLen, texCoord + float2(0.0, -off.y), albedoTex, linClamp, threshold, clampVal);
    if (texCoord.x - off.x > minC.x) nmap.x -= comp_gn_diff(origLen, texCoord + float2(-off.x, 0.0), albedoTex, linClamp, threshold, clampVal);

    nmap.xy *= normalMult * sqrt(genRes / 128.0) * (origOff / max(off, float2(1e-6)));
    nmap.xy = clamp(nmap.xy, float2(-1.0), float2(1.0));
    return normalize(normal + float3(nmap.xy, 0.0));
}
