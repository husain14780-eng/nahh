#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/lighting/cloudShadows.glsl
// M1 optimization: replaces tan(acos(d)) with exact algebraic sqrt(1 - d*d) / max(|d|, 1e-4)
inline float cr_alg_tan_acos(float d) {
    float clamped = clamp(d, -0.9999, 0.9999);
    float denom = abs(clamped) < 1e-4 ? (clamped < 0.0 ? -1e-4 : 1e-4) : clamped;
    return sqrt(max(1.0 - clamped * clamped, 0.0)) / denom;
}

inline float2 cr_cloud_shadow_offset(float3 worldPos, float3 lightVec, float3 eastVec, float3 northVec, float cloudAlt) {
    float dist = cloudAlt - worldPos.y;
    float eTan = cr_alg_tan_acos(dot(eastVec, lightVec));
    float nTan = cr_alg_tan_acos(dot(northVec, lightVec));
    return float2(dist / eTan, dist / nTan);
}
