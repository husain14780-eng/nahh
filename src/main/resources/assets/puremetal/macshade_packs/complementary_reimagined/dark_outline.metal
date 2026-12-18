#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/misc/darkOutline.glsl

inline float3 comp_dark_outline(
    float3 color,
    float2 texCoord,
    float linearZ0,
    float farPlane,
    float2 invView,
    texture2d<float> depthTex,
    sampler linClamp,
    bool thick
) {
    constexpr float2 offsets[12] = {
        float2( 1.0, 0.0), float2(-1.0, 1.0), float2( 0.0, 1.0), float2( 1.0, 1.0),
        float2(-2.0, 2.0), float2(-1.0, 2.0), float2( 0.0, 2.0), float2( 1.0, 2.0),
        float2( 2.0, 2.0), float2(-2.0, 1.0), float2( 2.0, 1.0), float2( 2.0, 0.0)
    };

    float outline = 1.0;
    float z = linearZ0 * farPlane * 2.0;
    int count = thick ? 12 : 4;

    for (int i = 0; i < count; i++) {
        float2 off = invView * offsets[i];
        float zA = depthTex.sample(linClamp, texCoord + off).r;
        float zB = depthTex.sample(linClamp, texCoord - off).r;
        outline *= clamp(1.0 - (z - (zA + zB) * farPlane), 0.0, 1.0);
    }

    if (outline < 0.909091) {
        return mix(color, float3(0.0), saturate(1.0 - outline * 1.1));
    }
    return color;
}
