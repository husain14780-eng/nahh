#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/colors/colorMultipliers.glsl

inline float3 comp_light_color_mult(
    float3 morningMult,
    float3 noonMult,
    float3 nightMult,
    float3 rainMult,
    float invNoonFactor2,
    float sunVisibility2,
    float rainFactor
) {
    float3 m = mix(noonMult, morningMult, invNoonFactor2);
    m = mix(nightMult, m, sunVisibility2);
    float avg = dot(m, float3(0.33333334));
    return mix(m, avg * rainMult, rainFactor);
}

inline float3 comp_atm_color_mult(
    float3 morningAtm,
    float3 noonAtm,
    float3 nightAtm,
    float3 rainAtm,
    float invNoonFactor2,
    float sunVisibility2,
    float rainFactor
) {
    float3 m = mix(noonAtm, morningAtm, invNoonFactor2);
    m = mix(nightAtm, m, sunVisibility2);
    float avg = dot(m, float3(0.33333334));
    return mix(m, avg * rainAtm, rainFactor);
}
