#include <metal_stdlib>
using namespace metal;

// MacShade custom Fresnel & water SSR blend helper (Apple Metal FP16).
inline half3 macshade_water_ssr_blend(half3 waterBody, half3 ssrColor, half ssrHit, half3 normal, half3 viewDir, half clarity) {
    half ndv = saturate(dot(normal, -viewDir));
    half fresnel = half(0.02h) + half(0.98h) * pow(half(1.0h) - ndv, half(5.0h));
    half3 clearBody = mix(waterBody, waterBody * half3(0.92h, 1.04h, 1.08h), clarity);
    return mix(clearBody, ssrColor, saturate(fresnel * ssrHit));
}
