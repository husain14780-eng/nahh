#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/misc/worldOutline.glsl

inline float3 comp_world_outline(
    float3 color,
    float2 texCoord,
    float linearZ0,
    float2 invView,
    float thickness,
    float intensity,
    texture2d<float> depthTex,
    sampler linClamp
) {
    float2 scale = invView * thickness;
    float r0 = 1.0 / max(depthTex.sample(linClamp, texCoord + float2(-scale.x, -scale.y)).r, 1e-5);
    float r1 = 1.0 / max(depthTex.sample(linClamp, texCoord + float2(-scale.x,  scale.y)).r, 1e-5);
    float r2 = 1.0 / max(depthTex.sample(linClamp, texCoord + float2( scale.x, -scale.y)).r, 1e-5);
    float r3 = 1.0 / max(depthTex.sample(linClamp, texCoord + float2( scale.x,  scale.y)).r, 1e-5);
    float rA = 0.25 * (r0 + r1 + r2 + r3);
    float slope = (1.0 / max(linearZ0, 1e-5) - rA) * (linearZ0 * linearZ0);
    float threshold = max(linearZ0 / 2000.0 * thickness, 1e-6);
    float outline = clamp(slope / threshold, 0.0, 1.0) * intensity * 0.25;
    return color + min(color * outline, float3(outline));
}
