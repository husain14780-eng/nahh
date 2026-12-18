#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/misc/reprojection.glsl

inline float2 comp_reproject_uv(
    float3 viewPos,
    float4x4 viewInv,
    float3 cameraDelta,
    float4x4 prevView,
    float4x4 prevProj
) {
    float4 worldPos = viewInv * float4(viewPos, 1.0);
    worldPos.xyz += cameraDelta;
    float4 prevClip = prevProj * (prevView * worldPos);
    return (prevClip.xy / max(abs(prevClip.w), 1e-5)) * 0.5 + 0.5;
}
