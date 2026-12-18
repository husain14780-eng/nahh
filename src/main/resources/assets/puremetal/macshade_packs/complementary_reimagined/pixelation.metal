#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/misc/pixelation.glsl

inline float2 comp_compute_texel_offset(float2 uv, float4 texelSize) {
    float2 dUV = (floor(uv * texelSize.zw) + 0.5) * texelSize.xy - uv;
    float2 dS = dfdx(uv);
    float2 dT = dfdy(uv);

    float a = dot(dS, dS);
    float b = dot(dS, dT);
    float c = dot(dT, dT);
    float det = a * c - b * b;
    if (det <= a * c * 0.01) return float2(0.0);

    float2 proj = float2(dot(dUV, dS), dot(dUV, dT));
    return float2(c * proj.x - b * proj.y, a * proj.y - b * proj.x) / det;
}

inline float3 comp_texel_snap3(float3 value, float2 texelOffset) {
    if (all(texelOffset == float2(0.0))) return value;
    float3 off = clamp(dfdx(value) * texelOffset.x + dfdy(value) * texelOffset.y, float3(-1.0), float3(1.0));
    return value + off;
}
