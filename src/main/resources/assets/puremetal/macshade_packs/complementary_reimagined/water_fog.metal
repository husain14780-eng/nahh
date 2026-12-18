#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Unbound: lib/atmospherics/fog/waterFog.glsl
inline float cr_water_fog(float viewDist, float fogMult, bool highQuality) {
    float d = viewDist * fogMult * (highQuality ? (1.0 / 48.0) : (1.0 / 32.0));
    return 1.0 - exp(-(d * d));
}
