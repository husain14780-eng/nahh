#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/colors/lightAndAmbientColors.glsl (zero visual reduction)
struct CRLightPalette {
    float3 lightColor;
    float3 ambientColor;
    float3 shaftColor;
};

inline CRLightPalette cr_eval_light_colors(
    float3 skyColor,
    float noonFactor,
    float sunVisibility2,
    float rainFactor,
    float vsBrightness
) {
    float invNoon = 1.0 - noonFactor;

    float3 noonClearLight = float3(0.65, 0.55, 0.375) * 2.05;
    float3 noonClearShaft = float3(0.4, 0.75, 1.3);
    float3 noonClearAmb = pow(max(skyColor, float3(0.0)), float3(0.75)) * 0.85;

    float3 sunsetClearLight = pow(float3(0.64, 0.45, 0.3), float3(1.5 + invNoon)) * 5.0;
    float3 sunsetClearShaft = pow(float3(0.62, 0.39, 0.24), float3(1.5 + invNoon)) * 6.8;
    float3 sunsetClearAmb = noonClearAmb * float3(1.21, 0.92, 0.76) * 0.95;

    float3 nightClearLight = 0.9 * float3(0.15, 0.14, 0.20) * (0.4 + vsBrightness * 0.4);
    float3 nightClearShaft = float3(0.08, 0.12, 0.23);
    float3 nightClearAmb = 0.9 * float3(0.09, 0.12, 0.17) * (1.55 + vsBrightness * 0.77);

    float3 dayRainLight = float3(0.21, 0.16, 0.13) * 0.85 + noonFactor * float3(0.0, 0.02, 0.06);
    float3 dayRainAmb = float3(0.2, 0.2, 0.25) * (1.8 + 0.5 * vsBrightness);
    float3 nightRainLight = float3(0.03, 0.035, 0.05) * (0.5 + 0.5 * vsBrightness);
    float3 nightRainAmb = float3(0.16, 0.20, 0.3) * (0.75 + 0.6 * vsBrightness);

    float noonFactorShaft = noonFactor * noonFactor;
    float3 dayLight = mix(sunsetClearLight, noonClearLight, noonFactor);
    float3 dayShaft = mix(sunsetClearShaft, noonClearShaft, noonFactorShaft);
    float3 dayAmb = mix(sunsetClearAmb, noonClearAmb, noonFactor);

    float3 clearLight = mix(nightClearLight, dayLight, sunVisibility2);
    float3 clearShaft = mix(nightClearShaft, dayShaft, sunVisibility2);
    float3 clearAmb = mix(nightClearAmb, dayAmb, sunVisibility2);

    float3 rainLight = mix(nightRainLight, dayRainLight * 0.6, sunVisibility2) * 2.5;
    float3 rainAmb = mix(nightRainAmb, dayRainAmb * 1.4, sunVisibility2);

    CRLightPalette out;
    out.lightColor = mix(clearLight, rainLight, rainFactor);
    out.ambientColor = mix(clearAmb, rainAmb, rainFactor);
    out.shaftColor = mix(clearShaft, rainLight, rainFactor);
    return out;
}
