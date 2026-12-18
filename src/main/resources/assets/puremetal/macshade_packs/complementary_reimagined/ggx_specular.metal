#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/lighting/ggx.glsl
// Horizon Zero Dawn GGX area-light approximation for crisp sun/moon water & specular highlights.

inline float comp_get_NoH_squared(float radiusTan, float NoL, float NoV, float VoL) {
    float radiusCos = rsqrt(1.0 + radiusTan * radiusTan);

    float RoL = 2.0 * NoL * NoV - VoL;
    if (RoL >= radiusCos) return 1.0;

    float rOverLengthT = radiusCos * radiusTan * rsqrt(max(1.0 - RoL * RoL, 1e-6));
    float NoTr = rOverLengthT * (NoV - RoL * NoL);
    float VoTr = rOverLengthT * (2.0 * NoV * NoV - 1.0 - RoL * VoL);

    float triple = sqrt(clamp(1.0 - NoL * NoL - NoV * NoV - VoL * VoL + 2.0 * NoL * NoV * VoL, 0.0, 1.0));

    float NoBr = rOverLengthT * triple;
    float VoBr = rOverLengthT * (2.0 * triple * NoV);
    float NoLVTr = NoL * radiusCos + NoV + NoTr;
    float VoLVTr = VoL * radiusCos + 1.0 + VoTr;
    float p = NoBr * VoLVTr;
    float q = NoLVTr * VoLVTr;
    float s = VoBr * NoLVTr;
    float xNum = q * (-0.5 * p + 0.25 * VoBr * NoLVTr);
    float xDenom = p * p + s * (s - 2.0 * p) + NoLVTr * ((NoL * radiusCos + NoV) * VoLVTr * VoLVTr +
                   q * (-0.5 * (VoLVTr + VoL * radiusCos) - 0.5));
    float twoX1 = 2.0 * xNum / max(xDenom * xDenom + xNum * xNum, 1e-6);
    float sinTheta = twoX1 * xDenom;
    float cosTheta = 1.0 - twoX1 * xNum;
    NoTr = cosTheta * NoTr + sinTheta * NoBr;
    VoTr = cosTheta * VoTr + sinTheta * VoBr;

    float newNoL = NoL * radiusCos + NoTr;
    float newVoL = VoL * radiusCos + VoTr;
    float NoH = NoV + newNoL;
    float HoH = 2.0 * newVoL + 2.0;
    return clamp(NoH * NoH / max(HoH, 1e-6), 0.0, 1.0);
}

inline float comp_ggx(float3 normalM, float3 geoNormal, float3 viewPos, float3 lightVec, float NdotLmax0, float smoothnessG, bool highQuality) {
    float s = sqrt(clamp(smoothnessG * 0.9 + 0.1, 0.0, 1.0));
    float roughnessP = 1.35 - s;
    float r2 = roughnessP * roughnessP;
    float roughness = r2 * r2;

    float3 halfVec = normalize(lightVec - viewPos);
    float dotLH = clamp(dot(halfVec, lightVec), 1e-4, 1.0);
    float dotNV = dot(normalM, -viewPos);

    float dotNH;
    if (highQuality) {
        dotNH = comp_get_NoH_squared(0.01, NdotLmax0, dotNV, dot(-viewPos, lightVec));
    } else {
        float t = saturate(2.0 * NdotLmax0 * dotNV * length(halfVec) - dot(-viewPos, lightVec));
        dotNH = t * t;
    }

    float denom = dotNH * roughness - dotNH + 1.0;
    float D = roughness / (3.141592653589793 * max(denom * denom, 1e-6));
    const float f0 = 0.05;
    float F = exp2((-5.55473 * dotLH - 6.98316) * dotLH) * (1.0 - f0) + f0;

    float ndlTerm = max(NdotLmax0 * max(dot(geoNormal, lightVec), 0.0), 0.0);
    float NdotLmax0M = pow(ndlTerm, 0.33333334);
    float spec = max(NdotLmax0M * D * F / (dotLH * dotLH), 0.0);
    return spec / (0.125 * spec + 1.0);
}
