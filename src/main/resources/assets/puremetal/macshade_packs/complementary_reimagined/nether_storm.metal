#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/netherStorm.glsl

inline float comp_ns_hash(float3 p) {
    p = fract(p * 0.3183099 + 0.1);
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

inline float comp_ns_noise3d(float3 x) {
    float3 i = floor(x);
    float3 f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = comp_ns_hash(i + float3(0,0,0));
    float n100 = comp_ns_hash(i + float3(1,0,0));
    float n010 = comp_ns_hash(i + float3(0,1,0));
    float n110 = comp_ns_hash(i + float3(1,1,0));
    float n001 = comp_ns_hash(i + float3(0,0,1));
    float n101 = comp_ns_hash(i + float3(1,0,1));
    float n011 = comp_ns_hash(i + float3(0,1,1));
    float n111 = comp_ns_hash(i + float3(1,1,1));
    return mix(
        mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
        mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
        f.z
    );
}

inline float4 comp_nether_storm(
    float3 cameraPos,
    float3 nPlayerPos,
    float lViewPos1,
    float renderDistance,
    float netherViewLimit,
    float lowerAlt,
    float stormHeight,
    float stormIntensity,
    float frameTimeCounter,
    float dither,
    float3 netherColor,
    float blindness,
    bool lowQuality
) {
    float maxDist = min(min(renderDistance, netherViewLimit), 512.0);
    int sampleCount = max(int(maxDist / (lowQuality ? 16.0 : 8.0) + 0.001), 1);

    float3 traceAdd = (lowQuality ? 0.75 : 1.0) * nPlayerPos * (maxDist / float(sampleCount));
    float3 tracePos = cameraPos + traceAdd * dither;
    if (lowQuality) tracePos += traceAdd * float(sampleCount) * 0.25;

    float alpha = 0.0;
    for (int i = 0; i < sampleCount; i++) {
        tracePos += traceAdd;
        float lTrace = length(tracePos - cameraPos);
        if (lTrace > lViewPos1) break;

        float3 wind = float3(frameTimeCounter * 0.002);
        float3 p = tracePos * 0.001;
        p.y += p.x;
        p += comp_ns_noise3d(p - wind) * 0.01;
        p *= float3(2.0, 0.5, 2.0);

        float alt = abs(tracePos.y - lowerAlt);
        if (tracePos.y < lowerAlt) alt *= 10.0;
        alt = 1.0 - saturate(alt / max(stormHeight, 1.0));
        if (alt <= 0.0) continue;

        float fade = sqrt(max(1.0 - lTrace / max(maxDist, 1.0), 0.0));
        for (int h = 0; h < 4; h++) {
            float s = comp_ns_noise3d(p + wind);
            s *= s * alt;
            float s2 = s * s;
            alpha += (s2 * s2) * fade;
            p *= 2.0;
            wind *= -2.0;
        }
    }

    if (lowQuality) alpha *= 1.8;
    alpha = saturate(alpha * stormIntensity);
    float3 col = netherColor * 3.0 * (1.0 - blindness);
    return float4(col, alpha);
}
