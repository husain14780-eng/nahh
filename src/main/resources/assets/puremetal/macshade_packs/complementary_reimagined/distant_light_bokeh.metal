#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/misc/distantLightBokeh.glsl

inline float comp_distant_light_bokeh_mix(float lViewPos, float mipLevel) {
    return saturate(0.005 * (lViewPos - 60.0)) * saturate(mipLevel * 0.4);
}

inline void comp_apply_distant_light_bokeh(
    thread float4& color,
    float4 distantColor,
    thread float& emission,
    float distantEmission,
    float lViewPos,
    float mipLevel
) {
    float m = comp_distant_light_bokeh_mix(lViewPos, mipLevel);
    color = mix(color, distantColor, m);
    emission = mix(emission, distantEmission, m);
}
