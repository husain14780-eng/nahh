#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/volumetricLight/volumetricLight.glsl

inline float4 comp_distort_shadow(float4 shadowpos, float distortFactor) {
    shadowpos.xy *= (1.0 / max(distortFactor, 1e-4));
    shadowpos.z *= 0.2;
    return shadowpos * 0.5 + 0.5;
}

inline float3 comp_volumetric_light_tint(
    float3 lightColor,
    float sunVisibility,
    float rainFactor2,
    float nightFactor,
    float farPlane,
    float lViewPos1,
    float vsBrightness,
    thread float& outVlMult
) {
    float3 vlColor = lightColor;
    outVlMult = 1.0;

    if (sunVisibility < 0.5) {
        float nightMod = 0.3 + 0.4 * rainFactor2 + 0.5 * max(farPlane - lViewPos1, 0.0) / max(farPlane, 1.0);
        outVlMult *= nightMod;
        float e = 1.0 - max(1.0 - 1.5 * nightFactor, 0.0) + rainFactor2;
        vlColor = normalize(max(pow(max(vlColor, float3(1e-4)), float3(e)), float3(1e-4)));
        vlColor *= (0.0766 + 0.0766 * vsBrightness);
    }
    return vlColor;
}

inline float comp_volumetric_light_phase(
    float VdotL,
    float VdotU,
    float SdotU,
    float lViewPos1,
    float farPlane,
    float vlSceneIntensity,
    float rainFactor,
    float invNoonFactor2,
    float sunVisibility
) {
    float rainyNight = (1.0 - sunVisibility) * rainFactor;
    float VdotLM = max((VdotL + 1.0) * 0.5, 0.0);
    float VdotUmax0 = max(VdotU, 0.0);
    float skyShaftFactor = 0.5 * vlSceneIntensity;
    float um = mix((1.0 - VdotUmax0) * (1.0 - VdotUmax0), 1.0, skyShaftFactor);
    um = um * um * (3.0 - 2.0 * um);
    um = pow(max(um, 0.0), saturate(lViewPos1 / max(farPlane, 1.0)) * (3.0 - 2.0 * vlSceneIntensity));

    float vlTime = clamp(min(abs(SdotU) - 0.05, 0.15) / 0.15, 0.0, 1.0);
    float vlMult = mix(um * VdotLM, 1.0, 0.4 * rainyNight) * vlTime;
    vlMult *= mix(invNoonFactor2 * 0.875 + 0.125, 1.0, max(vlSceneIntensity, rainFactor));
    return vlMult * (1.4 - 0.4 * rainFactor);
}
