#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/refraction.glsl

inline float comp_approx_distance(float depth, float nearPlane, float farPlane) {
    return nearPlane * farPlane / max(farPlane - depth * farPlane, 1e-4);
}

inline float2 comp_water_refraction_uv(
    float2 texCoord,
    float3 worldPos,
    float lViewPos,
    float z0,
    float z1,
    float nearPlane,
    float farPlane,
    float fovScale,
    float frameTimeCounter,
    float refractionIntensity,
    bool unboundStyle,
    texture2d<float> noiseTex,
    sampler linWrap
) {
    float2 uvNoise = worldPos.xz * 0.02 + worldPos.y * 0.01 + 0.01 * frameTimeCounter;
    float2 n = noiseTex.sample(linWrap, uvNoise, level(0.0)).rb - float2(0.5);
    n *= refractionIntensity * fovScale / (3.0 + max(lViewPos, 0.0));
    n *= (unboundStyle ? 0.02 : 0.015);

    float approxDif = comp_approx_distance(z1, nearPlane, farPlane) - comp_approx_distance(z0, nearPlane, farPlane);
    n *= clamp(approxDif, 0.0, 1.0);
    return clamp(texCoord + n, float2(0.0), float2(1.0));
}
