#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/pomEffects.glsl

inline float2 comp_parallax_coord(
    float2 localStart,
    float3 viewVector,
    float4 atlasAM,
    float pomDepth,
    int pomQuality,
    float parallaxFade,
    float dither,
    texture2d<float> normalTex,
    sampler linClamp,
    float2 dcdx,
    float2 dcdy,
    thread float& outDepth
) {
    float invQ = 1.0 / float(max(pomQuality, 1));
    float2 uv0 = fract(localStart) * atlasAM.zw + atlasAM.xy;
    float4 n0 = normalTex.sample(linClamp, uv0, gradient2d(dcdx, dcdy));
    float2 nxy = n0.xy * 2.0 - 1.0;
    if (viewVector.z >= 0.0 || n0.a >= (1.0 - invQ) || (nxy.x + nxy.y) <= -1.999) {
        outDepth = n0.a;
        return localStart;
    }

    float2 interval = viewVector.xy * (0.25 * (1.0 - parallaxFade) * pomDepth) / max(-viewVector.z * float(pomQuality), 1e-4);
    float texDepth = n0.a;
    float i = dither;
    float2 lc = localStart;
    for (; i < float(pomQuality) && texDepth <= 1.0 - i * invQ; i += 1.0) {
        lc = localStart + i * interval;
        float2 suv = fract(lc) * atlasAM.zw + atlasAM.xy;
        texDepth = normalTex.sample(linClamp, suv, gradient2d(dcdx, dcdy)).a;
    }
    outDepth = texDepth;
    return fract(localStart + max(i - 1.0, 0.0) * interval);
}

inline float comp_parallax_shadow(
    float height,
    float2 localCoord,
    float3 lightTS,
    float4 atlasAM,
    float pomDepth,
    float parallaxFade,
    float dither,
    texture2d<float> normalTex,
    sampler linClamp,
    float2 dcdx,
    float2 dcdy
) {
    float shadow = 1.0;
    float2 dirXY = lightTS.xy * pomDepth;
    for (int i = 0; i < 4 && shadow >= 0.01; i++) {
        float stepLC = 0.025 * (float(i) + dither);
        float currH = height + lightTS.z * stepLC;
        float2 suv = fract(localCoord + dirXY * stepLC) * atlasAM.zw + atlasAM.xy;
        float offH = normalTex.sample(linClamp, suv, gradient2d(dcdx, dcdy)).a;
        shadow *= clamp(1.0 - (offH - currH) * 4.0, 0.0, 1.0);
    }
    return mix(shadow, 1.0, parallaxFade);
}
