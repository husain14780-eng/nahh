#include <metal_stdlib>
using namespace metal;

inline float3 pm_bloom_prefilter(float3 color, float threshold, float knee) {
    float lum = max(color.r, max(color.g, color.b));
    float soft = clamp(lum - threshold + knee, 0.0, 2.0 * knee);
    soft = (soft * soft) / (4.0 * knee + 1e-4);
    float contribution = max(soft, lum - threshold) / max(lum, 1e-4);
    return color * saturate(contribution);
}

inline float3 pm_bloom_blur_9tap(
    texture2d<float, access::sample> tex,
    sampler smp,
    float2 uv,
    float2 dirTexel
) {
    constexpr float w0 = 0.227027;
    constexpr float w1 = 0.1945946;
    constexpr float w2 = 0.1216216;
    constexpr float w3 = 0.054054;
    constexpr float w4 = 0.016216;

    float3 sum = tex.sample(smp, uv).rgb * w0;
    sum += (tex.sample(smp, uv + dirTexel * 1.0).rgb + tex.sample(smp, uv - dirTexel * 1.0).rgb) * w1;
    sum += (tex.sample(smp, uv + dirTexel * 2.0).rgb + tex.sample(smp, uv - dirTexel * 2.0).rgb) * w2;
    sum += (tex.sample(smp, uv + dirTexel * 3.0).rgb + tex.sample(smp, uv - dirTexel * 3.0).rgb) * w3;
    sum += (tex.sample(smp, uv + dirTexel * 4.0).rgb + tex.sample(smp, uv - dirTexel * 4.0).rgb) * w4;
    return sum;
}
