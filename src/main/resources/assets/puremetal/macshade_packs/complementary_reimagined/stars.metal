#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/stars.glsl

inline float comp_star_noise(float2 pos) {
    return fract(sin(dot(pos, float2(12.9898, 4.1414))) * 43758.54953);
}

inline float2 comp_star_coord(float3 viewDirWorld, float sphereness, float syncedTime) {
    float3 wpos = normalize(viewDirWorld);
    float denom = max(abs(wpos.y + length(wpos.xz) * sphereness), 1e-4);
    float3 sc = wpos / denom;
    sc.x += 0.006 * syncedTime;
    return sc.xz;
}

inline float3 comp_stars(float2 starCoord, float VdotU, float VdotS, float invRainFactor, float invNoonFactor2, float sunVisibility, int starAmount) {
    if (starAmount <= 0 || VdotU < 0.0) return float3(0.0);

    float2 sc = floor(starCoord * 0.2 * 1024.0) / 1024.0;
    float star = comp_star_noise(sc) * comp_star_noise(sc + 0.1) * comp_star_noise(sc + 0.23);

    if (starAmount == 1)      { star = (star - 0.82) * 2.0; }
    else if (starAmount == 2) { star = (star - 0.70); }
    else if (starAmount == 3) { star = (star - 0.62) * 0.75; }
    else                      { star = (star - 0.52) * 0.55; }

    star = max(star, 0.0);
    star *= star;

    float invN2 = invNoonFactor2 * invNoonFactor2;
    star *= saturate(VdotU * 3.0) * max(1.0 - pow(abs(VdotS) * 1.002, 100.0), 0.0);
    star *= invRainFactor * (invN2 * invN2) * (1.0 - 0.5 * sunVisibility);

    return 40.0 * star * float3(0.38, 0.4, 0.5);
}
