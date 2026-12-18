#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/colors/skyColors.glsl (zero visual reduction)
struct CRSkyPalette {
    float3 up;
    float3 middle;
    float3 down;
};

inline CRSkyPalette cr_eval_sky_colors(
    float3 skyColor,
    float sunFactor,
    float noonFactor,
    float rainStrength,
    float rainFactor,
    float rainFactor2,
    float dayMix
) {
    float3 skyColorSqrt = sqrt(max(skyColor, float3(0.0)));
    float invRain = 1.0 - rainStrength;
    float invRain2 = invRain * invRain;
    float3 skyColorM = mix(max(skyColorSqrt, float3(0.63, 0.67, 0.73)), skyColorSqrt, invRain2);
    float3 skyColorM2 = mix(max(skyColor, sunFactor * float3(0.265, 0.295, 0.35)), skyColor, invRain2);

    float3 nuscWeatherM = float3(0.1, 0.0, 0.1);
    float3 nmscWeatherM = float3(-0.1, -0.4, -0.6) + float3(0.0, 0.06, 0.12) * noonFactor;
    float3 ndscWeatherM = float3(-0.15, -0.3, -0.42) + float3(0.0, 0.02, 0.08) * noonFactor;

    float3 noonUp = pow(max(skyColorM, float3(0.0)), float3(2.9)) * (float3(0.85, 0.92, 0.81) + rainFactor * nuscWeatherM);
    float3 noonMid = skyColorM * (float3(1.4, 1.3, 1.3) + rainFactor * nmscWeatherM) + noonUp * 0.25;
    float3 noonDown = skyColorM * (float3(0.9) + rainFactor * ndscWeatherM) + noonUp * 0.25;

    float3 sunsetUp = skyColorM2 * (float3(0.72, 0.522, 0.47) + float3(0.1, 0.2, 0.35) * rainFactor2);
    float3 sunsetMid = skyColorM2 * (float3(1.8, 1.3, 1.2) + float3(0.15, 0.25, -0.05) * rainFactor2);
    float3 sunsetDownP = float3(1.45, 0.86, 0.5) - float3(0.8, 0.3, 0.0) * rainFactor;
    float3 sunsetDown = sunsetDownP * 0.5 + 0.25 * sunsetMid;

    float invNoon = 1.0 - noonFactor;
    float invNoon2 = invNoon * invNoon;
    float3 dayUp = mix(noonUp, sunsetUp, invNoon2);
    float3 dayMid = mix(noonMid, sunsetMid, invNoon2);
    float3 dayDown = mix(noonDown, sunsetDown, invNoon2);

    float3 nightColFactor = 0.9 * float3(0.07, 0.14, 0.24) * (1.0 - 0.5 * rainFactor) + skyColor;
    float3 nightUp = pow(max(nightColFactor, float3(0.0)), float3(0.90)) * 0.45;
    float3 nightMid = sqrt(max(nightUp, float3(0.0))) * 0.65;
    float3 nightDown = nightMid * float3(0.82, 0.82, 0.88);

    CRSkyPalette out;
    out.up = mix(nightUp, dayUp, dayMix);
    out.middle = mix(nightMid, dayMid, dayMix);
    out.down = mix(nightDown, dayDown, dayMix);
    return out;
}
