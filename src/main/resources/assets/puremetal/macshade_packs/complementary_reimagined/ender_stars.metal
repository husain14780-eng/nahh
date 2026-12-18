#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/enderStars.glsl

inline float comp_ender_star_noise(float2 pos) {
    return fract(sin(dot(pos, float2(12.9898, 4.1414))) * 43758.54953);
}

inline float3 comp_ender_stars(
    float3 worldDir,
    float VdotU,
    float3 endSkyColor,
    float cameraY,
    float beamHeightMult,
    float beamIntensity,
    float beamCenterAlt,
    float starIntensity
) {
    float3 wpos = normalize(worldDir);
    float denom = max(abs(wpos.y) + length(wpos.xz), 1e-4);
    float2 sc = (0.65 * wpos.xz / denom) * 0.5;
    if (VdotU < 0.0) sc += 100.0;
    sc = floor(sc * 1024.0) / 1024.0;

    float star = comp_ender_star_noise(sc) * comp_ender_star_noise(sc + 0.1) * comp_ender_star_noise(sc + 0.23);
    star = max(star - 0.7, 0.0);
    star *= star;

    float3 col = star * endSkyColor * 3000.0;
    float av = abs(VdotU);
    float m2 = (1.0 - av) * (1.0 - av);
    col *= min(m2 + 0.015, 0.05) + 0.015;

    float m3 = smoothstep(0.0, 0.25, av);
    float endBeamHeight = max(beamHeightMult * 200.0, 1.0);
    float beamFactor = beamIntensity * max(endBeamHeight - abs(beamCenterAlt - cameraY), 0.0) / endBeamHeight;
    col *= pow(max(m3, 1e-4), saturate(beamFactor + 0.001) * saturate(beamHeightMult));
    return col * starIntensity;
}
