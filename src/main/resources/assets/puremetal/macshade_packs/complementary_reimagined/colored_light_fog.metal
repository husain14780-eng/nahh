#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/atmospherics/fog/coloredLightFog.glsl
inline float3 cr_colored_fog_weight(float3 tracePos, float maxDist) {
    float lPos = length(tracePos);
    float lPosM = length(float3(tracePos.x, tracePos.y * 2.0, tracePos.z));
    float distFade = max(1.0 - lPosM / max(maxDist, 1e-3), 0.0);
    float nearFade = saturate(lPos * 0.03125);
    return float3(distFade * (nearFade * nearFade));
}
