#include <metal_stdlib>
using namespace metal;

inline float3 pm_motion_blur(
    texture2d<float, access::sample> sceneTex,
    sampler smp,
    float2 uv,
    float2 velocity,
    float strength,
    int samples
) {
    float2 v = velocity * strength;
    constexpr float maxLen = 0.025;
    float vLen = length(v);
    if (vLen > maxLen) v *= (maxLen / vLen);

    int count = max(samples, 1);
    float3 accum = float3(0.0);
    for (int i = 0; i < count; ++i) {
        float t = (float(i) / float(max(count - 1, 1))) - 0.5;
        accum += sceneTex.sample(smp, clamp(uv + v * t, 0.001, 0.999)).rgb;
    }
    return accum / float(count);
}
