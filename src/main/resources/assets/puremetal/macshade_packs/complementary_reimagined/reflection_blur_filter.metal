#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/reflectionBlurFilter.glsl
// Bilateral Gaussian reflection blur with normal & depth edge rejection.

inline float4 comp_reflection_blur_filter(
    float2 texCoord,
    float3 centerNormal,
    float linearZ0,
    float fresnel,
    float smoothnessD,
    float farPlane,
    float2 invView,
    float dither,
    texture2d<float> reflTex,
    texture2d<float> normalTex,
    texture2d<float> depthTex,
    sampler linClamp
) {
    constexpr float spatialFactor = 2.5;
    constexpr float spatialFactorM = 2.0 * spatialFactor * spatialFactor;

    float s2 = smoothnessD * smoothnessD; float s4 = s2 * s2; float s8 = s4 * s4;
    float2 texelSize = (3.0 + 6.0 * dither) * invView * (1.0 - 0.75 * s8);

    float f2 = fresnel * fresnel;
    float depthThresh = (2.0 + f2 * f2 * 35.0) / max(farPlane, 1.0);
    float normThresh = 0.1 + 0.075 * dither;

    float4 sum = float4(0.0);
    float wSum = 0.0;

    for (int dy = -2; dy <= 2; dy++) {
        for (int dx = -2; dx <= 2; dx++) {
            float2 sc = texCoord + float2(float(dx), float(dy)) * texelSize;
            float3 nSample = normalTex.sample(linClamp, sc).rgb;
            if (length(centerNormal - nSample) > normThresh) continue;
            if (abs(depthTex.sample(linClamp, sc).r - linearZ0) > depthThresh) continue;

            float w = exp(-float(dx * dx + dy * dy) / spatialFactorM);
            sum += reflTex.sample(linClamp, sc) * w;
            wSum += w;
        }
    }

    return (wSum > 1e-5) ? (sum / wSum) : reflTex.sample(linClamp, texCoord);
}
