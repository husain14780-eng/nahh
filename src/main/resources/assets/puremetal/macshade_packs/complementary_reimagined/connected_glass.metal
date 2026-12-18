#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/connectedGlass.glsl

inline float2 comp_glass_mid_coord(float2 texCoord, float2 signMidCoordPos, float2 absMidCoordPos) {
    return (texCoord - signMidCoordPos * absMidCoordPos) - 0.00001;
}

inline float4 comp_simple_connected_glass(texture2d<float> tex, sampler linClamp, float2 texCoord, float2 signMidCoordPos, float2 absMidCoordPos) {
    float2 mid = comp_glass_mid_coord(texCoord, signMidCoordPos, absMidCoordPos);
    return tex.sample(linClamp, mid - 0.125 * absMidCoordPos, level(0.0));
}
