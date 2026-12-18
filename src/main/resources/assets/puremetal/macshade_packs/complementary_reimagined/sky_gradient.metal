#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/sky.glsl

inline float3 comp_get_sky(
    float VdotU,
    float VdotS,
    float sunFactor,
    float sunVisibility,
    float nightFactor,
    float invNoonFactor,
    float rainFactor2,
    float3 nightUp, float3 dayUp,
    float3 nightMid, float3 dayMid,
    float3 nightDown, float3 dayDown,
    float3 sunsetDownP,
    float3 waterFogColor,
    bool doGround,
    bool isEyeInWater
) {
    float nightSqrt2 = sqrt(max(nightFactor, 0.0));
    float nightM = sqrt(max(nightSqrt2, 0.0)) * 0.4;
    float sm1 = max(VdotS, 0.0); sm1 *= sm1;
    float sm2 = sm1 * sm1;
    float negS = max(-VdotS, 0.0); float sm3 = negS * negS; sm3 *= sm3;
    float VdotUmax0 = max(VdotU, 0.0);
    float invRain = 1.0 - rainFactor2;

    float3 upCol = mix(nightUp * (1.5 - 0.5 * nightSqrt2 + nightM * sm3 * 1.5), dayUp, sunFactor);
    float3 midCol = mix(nightMid * (3.0 - 2.0 * nightSqrt2), dayMid * (1.0 + sm2 * 0.3), sunFactor);
    float3 downCol = mix(nightDown, dayDown, (sunFactor + sunVisibility) * 0.5);

    float um1 = (1.0 - VdotUmax0) * (1.0 - VdotUmax0);
    um1 = pow(max(um1, 0.0), (1.0 - sm2 * 0.4) * (1.15 - 0.15 * rainFactor2));
    um1 = mix(um1, 1.0, rainFactor2 * 0.15);
    float3 finalSky = mix(upCol, midCol, um1);

    float um2 = (1.0 - abs(VdotU)); um2 *= um2;
    um2 = um2 * um2 * (3.0 - 2.0 * um2);
    um2 *= (0.7 - nightM + sm1 * (0.3 + nightM)) * invNoonFactor * sunFactor;
    finalSky = mix(finalSky, sunsetDownP * (1.0 + sm1 * 0.3), um2 * invRain);

    float um3 = saturate(max(-VdotU + 0.08, 0.0) / 0.35);
    um3 = um3 * um3 * (3.0 - 2.0 * um3);
    float3 sg = float3(um3 * um3, sqrt(max(um3, 0.0)), pow(max(um3, 0.0), 0.33333334));
    sg = mix(float3(um3), sg, 0.75 - 0.5 * rainFactor2);
    finalSky = mix(finalSky, downCol, sg);

    if (doGround) {
        float g = 1.0 + min(VdotU, 0.0); g *= g;
        finalSky *= g * g * (3.0 - 2.0 * g);
    }
    if (isEyeInWater) {
        finalSky = mix(finalSky * 3.0, waterFogColor, 1.0 - VdotUmax0 * VdotUmax0);
    }
    return finalSky;
}
