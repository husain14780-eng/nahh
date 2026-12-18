#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/fog/bloomFog.glsl + caveFactor.glsl

inline float comp_cave_factor(float cameraY, float oceanAltitude, float eyeBrightnessM) {
    return clamp(1.0 - cameraY / max(oceanAltitude, 1.0), 0.0, max(1.0 - eyeBrightnessM, 0.0));
}

inline float comp_bloom_fog(
    float lViewPos,
    float rainFactor2,
    float sunFactor,
    float eyeBrightnessM,
    float caveFactor,
    float bloomStrength,
    int isEyeInWater,
    bool isOverworld,
    bool isNether,
    float renderDistance,
    float netherViewLimit
) {
    const float rainBloomAdd   = 8.0;
    const float nightBloomAdd  = 3.0;
    const float caveBloomAdd   = 14.0;
    const float waterBloomAdd  = 14.0;
    const float netherBloomAdd = 14.0;

    float bloomFog = 0.0;
    float bloomFogMult = 0.0;

    if (isOverworld) {
        float x = 1.0 - exp(-lViewPos * (0.02 + 0.04 * float(isEyeInWater == 1)));
        float x2 = x * x;
        bloomFog = x2 * x2;
        if (isEyeInWater != 1) {
            bloomFogMult = (rainFactor2 * rainBloomAdd + nightBloomAdd * (1.0 - sunFactor)) * eyeBrightnessM;
            bloomFogMult += caveFactor * caveBloomAdd;
        } else {
            bloomFogMult = waterBloomAdd;
        }
    } else if (isNether) {
        float farM = min(renderDistance, netherViewLimit);
        float t = lViewPos / clamp(farM, 96.0, 512.0);
        bloomFog = 1.0 - exp(-8.0 * t * t * t);
        bloomFog *= float(isEyeInWater == 0);
        bloomFogMult = netherBloomAdd;
    }

    bloomFogMult *= bloomStrength * 8.33333;
    return 1.0 + bloomFog * bloomFogMult;
}
