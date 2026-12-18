#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/atmospherics/clouds/reimaginedClouds.glsl
constant float CR_CLOUD_STRETCH = 4.2;
constant float CR_CLOUD_ROUNDNESS = 0.125;

inline float cr_cloud_threshold(float traceY, float cloudAltitude) {
    float t = clamp(abs(cloudAltitude - traceY) / CR_CLOUD_STRETCH, 0.001, 0.999);
    t = t * t;
    t = t * t;
    t = t * t;
    return t * 0.5 + 0.25;
}

inline float2 cr_rounded_cloud_coord(float2 pos, float roundness) {
    float2 f = fract(pos);
    float2 i = floor(pos);
    float2 s = smoothstep(0.0, max(roundness, 1e-4), f) * (1.0 - smoothstep(1.0 - roundness, 1.0, f));
    return i + mix(float2(0.5), f, s);
}
