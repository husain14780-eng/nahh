#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Unbound: lib/atmospherics/clouds/unboundClouds.glsl
constant float CR_UNBOUND_STRETCH = 18.0;
constant float CR_UNBOUND_NARROWNESS = 0.00012;

inline float cr_unbound_cloud_density(texture3d<float> shape, sampler s, float3 tracePos, float windOffset, float cloudPlayerPosY, float sizeMult, float speedMult) {
    float3 p = tracePos * CR_UNBOUND_NARROWNESS * sizeMult;
    float wind = 0.0006 * windOffset * speedMult * sizeMult;
    float noise = 0.0;
    float persist = 1.0;
    float total = 0.0;
    for (int i = 0; i < 4; i++) {
        noise += shape.sample(s, p - float3(0.0, 0.0, wind)).x * persist;
        total += persist;
        p *= 3.0;
        wind *= 0.5;
        persist *= 0.5;
    }
    float n = noise / max(total, 1e-4);
    float aboveAdd = 0.1 * saturate(-cloudPlayerPosY / (CR_UNBOUND_STRETCH * 2.0));
    return (n * n) * (0.8 + aboveAdd);
}
