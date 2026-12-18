#include <metal_stdlib>
using namespace metal;

inline float pm_puddle_hash(float2 p) {
    return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453123);
}

inline float pm_puddle_noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(pm_puddle_hash(i + float2(0.0, 0.0)), pm_puddle_hash(i + float2(1.0, 0.0)), u.x),
        mix(pm_puddle_hash(i + float2(0.0, 1.0)), pm_puddle_hash(i + float2(1.0, 1.0)), u.x),
        u.y
    );
}

inline float pm_compute_rain_puddles(
    float3 worldPos,
    float3 worldNormal,
    float skyLight,
    float rainStrength,
    float timeSec
) {
    float upMask = smoothstep(0.65, 0.95, worldNormal.y);
    float skyMask = smoothstep(0.75, 0.95, skyLight);
    float n1 = pm_puddle_noise(worldPos.xz * 0.12);
    float n2 = pm_puddle_noise(worldPos.xz * 0.37 + float2(timeSec * 0.02, -timeSec * 0.015));
    float mask = smoothstep(0.42, 0.68, n1 * 0.7 + n2 * 0.3);
    return saturate(mask * upMask * skyMask * rainStrength);
}

inline void pm_apply_puddle_material(
    thread float3& albedo,
    thread float& smoothness,
    thread float3& normal,
    float puddleFactor
) {
    albedo *= mix(1.0, 0.72, puddleFactor);
    smoothness = mix(smoothness, 0.94, puddleFactor);
    normal = normalize(mix(normal, float3(0.0, 1.0, 0.0), puddleFactor * 0.85));
}
