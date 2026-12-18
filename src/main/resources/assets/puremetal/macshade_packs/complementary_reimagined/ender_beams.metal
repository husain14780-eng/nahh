#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/volumetricLight/enderBeams.glsl

inline float comp_beam_noise(float2 planeCoord, float2 wind, texture2d<float> noiseTex, sampler linWrap) {
    float n = noiseTex.sample(linWrap, planeCoord * 0.175 - wind, level(0.0)).b * 0.5;
    n += noiseTex.sample(linWrap, planeCoord * 0.04375 + wind * 0.5, level(0.0)).b * 2.0;
    n += noiseTex.sample(linWrap, planeCoord * 0.7 - wind, level(0.0)).b * 0.5;
    return n * (1.0 / 3.0);
}

inline float3 comp_draw_ender_beams(
    float vlFactor,
    float3 playerPos,
    float2 cameraPosXZ,
    float cameraY,
    float3 ambientColor,
    float3 endOrangeCol,
    float beamHeight,
    float beamCenterAlt,
    float beamIntensity,
    float frameTimeCounter,
    float scale,
    texture2d<float> noiseTex,
    sampler linWrap
) {
    float lXZ = length(playerPos.xz);
    float2 wind = float2(frameTimeCounter * 0.001);
    float2 planeCoord = (playerPos.xz + cameraPosXZ) * 0.0007 * scale;

    float noise = comp_beam_noise(planeCoord, wind, noiseTex, linWrap);
    float fireNoise = noiseTex.sample(linWrap, abs(planeCoord * 0.1) - wind, level(0.0)).b;

    float uncenteredDist = (2000.0 * noise * noise + 40.0 * fireNoise) * 0.001 * beamHeight * (250.0 + 0.5 * lXZ);
    float altDis = abs((playerPos.y + cameraY) - beamCenterAlt);
    float altFactor = 0.5 * smoothstep(uncenteredDist, 0.0, altDis)
                    + 0.5 * smoothstep(4.0 * uncenteredDist, 0.0, altDis);

    float nMix = noise * noise * 0.7 + 0.3 * fireNoise;
    float a2 = altFactor * altFactor;
    nMix *= (a2 * a2);
    nMix = pow(max(nMix, 0.0), 1.75);

    float3 a3 = ambientColor * ambientColor * ambientColor;
    float3 beamPurple = normalize(max(a3, float3(1e-5))) * (2.5 - vlFactor);
    float3 beamOrange = endOrangeCol * (300.0 + 700.0 * vlFactor * 1.5);

    float fn = fireNoise - 0.5; float fn2 = fn * fn;
    float3 beamColor = beamPurple + beamOrange * (0.0015 + 0.2 * smoothstep(0.0, 256.0, lXZ) * (fn2 * fn2));
    float3 beams = nMix * beamIntensity * beamColor * (1.0 + smoothstep(0.0, 128.0, lXZ));
    return select(beams, float3(0.0), isnan(beams));
}
