#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/customEmission.glsl

inline float comp_custom_emission(float4 specularMap, float4 specularMapLod0, float intensity, bool labPBR) {
    if (intensity <= 0.0) return 0.0;
    float e = 0.0;
    if (!labPBR) {
        e = specularMap.b;
    } else {
        float em = (specularMap.a < 1.0) ? specularMap.a : 0.0;
        float em0 = (specularMapLod0.a < 1.0) ? specularMapLod0.a : 0.0;
        e = min(em, em0);
    }
    return e * 0.03 * intensity;
}
