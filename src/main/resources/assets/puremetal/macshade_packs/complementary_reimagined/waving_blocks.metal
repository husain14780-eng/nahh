#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/wavingBlocks.glsl

inline float3 comp_wave_offset(float3 worldPos, float time, float windStrength, float speed, bool isFoliage) {
    float t = time * speed;
    if (isFoliage) {
        float w1 = sin(t * 2.1 + worldPos.x * 0.7 + worldPos.z * 0.5);
        float w2 = cos(t * 1.7 + worldPos.z * 0.8 + worldPos.y * 0.4);
        return float3(w1 * 0.045, w2 * 0.015, w2 * 0.035) * windStrength;
    }
    // Tall grass / crops / vines
    float g = sin(t * 2.6 + worldPos.x * 1.1 + worldPos.z * 0.9);
    float c = cos(t * 2.0 + worldPos.z * 1.2 - worldPos.x * 0.6);
    return float3(g * 0.06, 0.0, c * 0.045) * windStrength;
}
