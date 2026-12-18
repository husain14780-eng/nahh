#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/worldSpaceRef.glsl

inline float3 comp_world_space_reflect(float3 viewDirWorld, float3 normalWorld, float roughness, float hashJitter) {
    float3 r = reflect(normalize(viewDirWorld), normalize(normalWorld));
    float spread = roughness * roughness * 0.08 * (hashJitter - 0.5);
    return normalize(r + float3(spread, -spread * 0.5, spread));
}
