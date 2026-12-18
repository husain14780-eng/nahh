#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/lighting/smoothLighting.glsl

inline float comp_tweaked_smooth_lightmap(float light, float vsBrightness, float xlightCurve) {
    float steep = 2.8 - 0.6 * vsBrightness + xlightCurve;
    float calm  = 2.8 + 0.6 * vsBrightness - xlightCurve;
    float l2 = light * light;
    float l4 = l2 * l2;
    return pow(max((l4 * l4) * steep + light * calm, 0.0), 2.25);
}
