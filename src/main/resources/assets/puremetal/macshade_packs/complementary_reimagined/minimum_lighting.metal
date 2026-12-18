#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/lighting/minimumLighting.glsl

inline float3 comp_minimum_lighting(float lightmapYM, float vsBrightness, float caveLightingScale, float nightVision, bool isEnd) {
    float3 minLighting = float3(0.0);
    if (!isEnd && caveLightingScale > 0.0) {
        minLighting = float3(0.005625 + vsBrightness * 0.043) * caveLightingScale;
        minLighting *= float3(0.45, 0.475, 0.6);
        minLighting *= (1.0 - lightmapYM);
    }
    minLighting += nightVision * float3(0.5, 0.5, 0.75);
    return max(minLighting, float3(0.0));
}
