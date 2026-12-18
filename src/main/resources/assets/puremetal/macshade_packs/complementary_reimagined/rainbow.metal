#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/rainbow.glsl

inline float3 comp_rainbow(
    float3 translucentMult,
    float z0,
    float z1,
    float lViewPos,
    float lViewPos1,
    float farPlane,
    float VdotL,
    float VdotU,
    float SdotU,
    float noonFactor,
    float wetness,
    float invRainFactor,
    float inRainy,
    float caveFactor,
    float rainbowDiameter,
    float dither,
    bool afterRainOnly,
    bool isEyeInWater
) {
    float rainbowTime = saturate(max(SdotU - 0.1, 0.0) / 0.15);
    float n2 = noonFactor * noonFactor; float n4 = n2 * n2;
    rainbowTime = clamp(rainbowTime - (n4 * n4) * 8.0, 0.0, 0.85);
    if (afterRainOnly) {
        rainbowTime *= sqrt(max(wetness - 0.333, 0.0) * 1.5) * invRainFactor * inRainy;
    }
    if (rainbowTime <= 0.001) return float3(0.0);

    float rainbowLength = farPlane * 0.9;
    float lv1 = (z1 == 1.0) ? rainbowLength : lViewPos1;

    float rainbowCoord = saturate(1.0 - (VdotL + 0.75) / max(0.0625 * rainbowDiameter, 1e-4));
    float rf = rainbowCoord * (1.0 - rainbowCoord) * 3.7;
    float rf2 = rf * rf;
    float dRatio = saturate(lv1 / max(rainbowLength, 1.0));
    float rainbowFactor = (rf2 * rf2) * (dRatio * dRatio) * rainbowTime * (1.0 - caveFactor);
    if (rainbowFactor <= 0.0) return float3(0.0);

    float rcM = pow(rainbowCoord, 1.4 + max(rainbowCoord - 0.5, 0.0) * 1.6);
    rcM = smoothstep(0.0, 1.0, rcM) * 0.85 + (dither - 0.5) * 0.1;

    float3 offset = float3(-0.55, 4.3, 2.2);
    float3 rainbow = clamp(abs(fmod(rcM * 6.0 + offset, 6.0) - 3.0) - 1.0, 0.0, 1.0);
    rainbow += clamp(abs(fmod((rcM + 0.1) * 6.0 + offset, 6.0) - 3.0) - 1.0, 0.0, 1.0);
    rainbow += clamp(abs(fmod((rcM - 0.1) * 6.0 + offset, 6.0) - 3.0) - 1.0, 0.0, 1.0);
    rainbow *= (1.0 / 3.0);

    float redBump = max(rainbowCoord - 0.5, 0.0);
    rainbow.r += (redBump * redBump) * max(1.0 - rainbowCoord, 0.0) * 26.0;
    rainbow = pow(max(rainbow, float3(0.0)), float3(2.2)) * float3(0.25, 0.075, 0.25) * 3.0;

    if (z1 > z0 && lViewPos < rainbowLength) {
        rainbow *= mix(translucentMult, float3(1.0), lViewPos / max(rainbowLength, 1.0));
    }
    if (isEyeInWater) rainbow *= sqrt(max(VdotU, 0.0));
    return rainbow * rainbowFactor;
}
