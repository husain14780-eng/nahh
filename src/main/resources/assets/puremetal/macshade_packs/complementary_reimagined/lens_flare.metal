#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/misc/lensFlare.glsl

inline float comp_base_lens(float2 texCoord, float2 lightPos, float aspectRatio, float fovMult, float size, float dist, float hardness, bool softPolygon) {
    float2 lc = (texCoord + (lightPos * dist - 0.5)) * float2(aspectRatio, 1.0);
    float shape;
    if (!softPolygon) {
        shape = length(lc);
    } else {
        float2 l2 = lc * lc;
        float2 l4 = l2 * l2;
        shape = 3.0 * sqrt(sqrt(l4.x * l4.x + l4.y * l4.y));
    }
    float lens = clamp(1.0 - shape / max(size * fovMult, 1e-4), 0.0, 1.0 / max(hardness, 1e-4)) * hardness;
    lens *= lens;
    return lens * lens;
}

inline float comp_ring_transform(float lf) {
    return pow(1.0 - pow(1.0 - pow(max(lf, 0.0), 0.25), 10.0), 5.0);
}

inline float3 comp_lens_flare(
    float2 texCoord,
    float2 lightPos,
    float aspectRatio,
    float fovMult,
    float sunFactor,
    float SdotU,
    float rainFactor,
    float intensity,
    bool isMoon,
    bool softPolygon
) {
    float str = length(lightPos * float2(aspectRatio, 1.0));
    str = pow(saturate(str * 8.0), 2.0) - saturate(str * 3.0 - 1.5);
    float flareFactor = str * (1.0 - rainFactor);

    float3 flare =
        comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.30, -0.45, 1.0, softPolygon) * float3(2.2, 1.2, 0.1) * 0.07 +
        comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.30,  0.10, 1.0, softPolygon) * float3(2.2, 0.4, 0.1) * 0.03 +
        comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.30,  0.30, 1.0, softPolygon) * float3(2.2, 0.2, 0.1) * 0.04 +
        comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.30,  0.50, 1.0, softPolygon) * float3(2.2, 0.4, 2.5) * 0.05 +
        comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.30,  0.70, 1.0, softPolygon) * float3(1.8, 0.4, 2.5) * 0.06 +
        comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.30,  0.90, 1.0, softPolygon) * float3(0.1, 0.2, 2.5) * 0.07;

    float rA = comp_ring_transform(comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.22, 0.44, 1.0, softPolygon));
    float rB = comp_ring_transform(comp_base_lens(texCoord, lightPos, aspectRatio, fovMult, 0.22, 0.46, 1.0, softPolygon));
    float ring = saturate(rB - rA);
    ring *= sqrt(ring) * max(1.0 - length(texCoord - lightPos - 0.5), 0.0);
    flare += ring * float3(0.10, 0.35, 2.50) * 1.5;

    if (isMoon) {
        float lum = dot(flare, float3(0.2126, 0.7152, 0.0722));
        flare = flare * 0.2 + lum * float3(0.3, 0.4, 0.6);
        flare *= saturate(1.0 - (SdotU + 0.1) * 5.0);
        flareFactor *= (intensity > 1.001) ? sqrt(intensity) : intensity;
    } else {
        flareFactor *= intensity;
        flare *= saturate((SdotU + 0.1) * 5.0);
    }

    return flare * max(flareFactor, 0.0);
}
