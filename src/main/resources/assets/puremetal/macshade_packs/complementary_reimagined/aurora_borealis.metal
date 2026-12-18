#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/auroraBorealis.glsl
// Supports both blocky Reimagined style and smooth multi-octave Unbound curtain style.

inline float3 comp_aurora_borealis(
    float3 worldDir,
    float2 cameraPosXZ,
    float VdotU,
    float dither,
    float sunVisibility,
    float rainFactor,
    float blindness,
    float moonPhase,
    float inSnowy,
    float syncedTime,
    float frameTimeCounter,
    float3 sqrtAtmColorMult,
    texture2d<float> noiseTex,
    sampler linWrap,
    bool unboundStyle,
    int sampleCount
) {
    float visibility = sqrt(saturate(VdotU * 1.5 - 0.225)) - sunVisibility - rainFactor - blindness;
    visibility *= (1.0 - VdotU * 0.9);
    visibility = max(visibility * inSnowy, visibility - moonPhase);
    if (visibility <= 0.0 || worldDir.y <= 1e-4) return float3(0.0);

    float3 aurora = float3(0.0);
    float2 projXZ = worldDir.xz / worldDir.y;
    float2 camM = cameraPosXZ * 0.0075;
    camM.x += syncedTime * 0.04;

    float sampleCountP = float(sampleCount) + (sampleCount >= 20 ? 5.0 : 10.0);
    float ditherM = dither + 5.0;
    float anim = frameTimeCounter * 0.001;

    for (int i = 0; i < sampleCount; i++) {
        float t = (float(i) + ditherM) / sampleCountP;
        float current = t * t;
        float2 planePos = projXZ * (0.8 + current) * 11.0 + camM;

        float n;
        if (!unboundStyle) {
            planePos = floor(planePos) * 0.0007;
            float base = 1.0 - 2.0 * abs(noiseTex.sample(linWrap, planePos, level(0.0)).b - 0.5);
            float b2 = base * base; float b4 = b2 * b2; float b8 = b4 * b4;
            n = b8 * b8 * pow(max(noiseTex.sample(linWrap, planePos * 100.0 + anim, level(0.0)).b, 0.0), 1.5);
        } else {
            planePos *= 0.0007;
            float base = 1.0 - 2.0 * abs(noiseTex.sample(linWrap, planePos, level(0.0)).r - 0.5);
            float b2 = base * base; float b4 = b2 * b2; float b8 = b4 * b4;
            n = b8 * b8;
            n *= noiseTex.sample(linWrap, planePos * 3.0 + anim, level(0.0)).b;
            n *= noiseTex.sample(linWrap, planePos * 5.0 - anim, level(0.0)).b;
        }

        float currentM = 1.0 - current;
        float cm2 = currentM * currentM;
        aurora += n * currentM * mix(float3(7.0, 2.2, 12.0), float3(6.0, 16.0, 12.0), cm2 * cm2);
    }

    aurora *= (unboundStyle ? 1.8 : 1.3) * sqrtAtmColorMult;
    return aurora * visibility / float(max(sampleCount, 1));
}
