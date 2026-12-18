#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/antialiasing/taa.glsl
// 5-tap Catmull-Rom history sampler (Filmic SMAA presentation) + AABB color clipping.

inline float3 comp_texture_catmull_rom(texture2d<float> tex, sampler linClamp, float2 texcoord, float2 viewSize) {
    float2 position = texcoord * viewSize;
    float2 centerPos = floor(position - 0.5) + 0.5;
    float2 f = position - centerPos;
    float2 f2 = f * f;
    float2 f3 = f * f2;

    constexpr float c = 0.7;
    float2 w0 = -c * f3 + 2.0 * c * f2 - c * f;
    float2 w1 = (2.0 - c) * f3 - (3.0 - c) * f2 + 1.0;
    float2 w2 = -(2.0 - c) * f3 + (3.0 - 2.0 * c) * f2 + c * f;
    float2 w3 = c * f3 - c * f2;

    float2 w12 = w1 + w2;
    float2 tc12 = (centerPos + w2 / max(w12, float2(1e-5))) / viewSize;
    float2 tc0 = (centerPos - 1.0) / viewSize;
    float2 tc3 = (centerPos + 2.0) / viewSize;

    float4 col = float4(tex.sample(linClamp, float2(tc12.x, tc0.y),  level(0.0)).rgb, 1.0) * (w12.x * w0.y)
               + float4(tex.sample(linClamp, float2(tc0.x,  tc12.y), level(0.0)).rgb, 1.0) * (w0.x  * w12.y)
               + float4(tex.sample(linClamp, float2(tc12.x, tc12.y), level(0.0)).rgb, 1.0) * (w12.x * w12.y)
               + float4(tex.sample(linClamp, float2(tc3.x,  tc12.y), level(0.0)).rgb, 1.0) * (w3.x  * w12.y)
               + float4(tex.sample(linClamp, float2(tc12.x, tc3.y),  level(0.0)).rgb, 1.0) * (w12.x * w3.y);
    return col.rgb / max(col.a, 1e-5);
}

inline float3 comp_clip_aabb(float3 q, float3 aabbMin, float3 aabbMax) {
    float3 center = 0.5 * (aabbMax + aabbMin);
    float3 extents = 0.5 * (aabbMax - aabbMin) + 1e-5;
    float3 v = q - center;
    float3 u = abs(v / extents);
    float maxU = max(u.x, max(u.y, u.z));
    return (maxU > 1.0) ? (center + v / maxU) : q;
}
