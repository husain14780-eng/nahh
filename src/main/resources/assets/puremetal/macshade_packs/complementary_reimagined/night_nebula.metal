#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/atmospherics/nightNebula.glsl
// Procedural 5-octave (standard) or 8-octave (HQ) FBM night nebula.

inline float comp_neb_rand(float2 p) {
    float d = dot(p, float2(23.5, 44.0));
    return fract(sin(fmod(d, 6.28318530718)) * 42350.45);
}

inline float comp_neb_noise(float2 p) {
    float2 i = floor(p);
    float2 j = fract(p);
    float2 u = j * j * (3.0 - 2.0 * j);
    float a = comp_neb_rand(i);
    float b = comp_neb_rand(i + float2(1.0, 0.0));
    float c = comp_neb_rand(i + float2(0.0, 1.0));
    float d = comp_neb_rand(i + float2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

inline float comp_neb_fbm(float2 p, float minimum, int octaves, bool doubleSmooth) {
    float val = 0.0;
    float amp = 0.5;
    for (int i = 0; i < octaves; i++) {
        val += comp_neb_noise(p) * amp;
        p *= 2.0;
        amp *= 0.5;
    }
    float s = (smoothstep(minimum, 1.0, val) - minimum) / max(1.0 - minimum, 1e-4);
    return doubleSmooth ? smoothstep(0.0, 1.0, s) : s;
}

inline float3 comp_night_nebula(
    float2 starUV,
    float VdotU,
    float VdotS,
    float nightFactor,
    float invRainFactor,
    float blindness,
    float syncedTime,
    float intensity,
    float3 sqrtAtmColorMult,
    bool hqOctaves
) {
    float nf = max(VdotU, 0.0) * saturate(nightFactor * 2.0);
    float nebulaFactor = (nf * nf) * invRainFactor - blindness;
    if (nebulaFactor < 0.001) return float3(0.0);

    int octaves = hqOctaves ? 8 : 5;
    float TIME = syncedTime * 0.003 + 15.0;
    float ts = TIME * 5.0;
    float zoom = 3.5;

    float2 uv2 = float2(zoom * starUV.x + 0.030 * ts * sin(0.07 * ts), zoom * starUV.y + 0.030 * ts * cos(0.06 * ts));
    float2 uv3 = float2(zoom * starUV.x + 0.027 * ts * sin(0.07 * ts), zoom * starUV.y + 0.025 * ts * cos(0.06 * ts));
    float2 uv4 = float2(zoom * starUV.x + 0.021 * ts * sin(0.07 * ts), zoom * starUV.y + 0.021 * ts * cos(0.07 * ts));
    float tide = 0.05 * sin(TIME);
    float tide2 = 0.06 * cos(0.3 * TIME);

    const float4 C1 = float4(0.41, 0.64, 0.97, 0.4);
    const float4 C2 = float4(0.81, 0.55, 0.21, 0.2);
    const float4 C3 = float4(0.51, 0.81, 0.98, 1.0);

    float4 neb = float4(0.0, 0.0, 0.0, 0.5 + 0.2 * sin(0.23 * TIME + starUV.x - starUV.y));
    neb += comp_neb_fbm(uv3, 0.24 + tide, octaves, false) * C1;
    neb += comp_neb_fbm(uv2 * 0.9, 0.33 - tide, octaves, true) * C2;
    neb = mix(neb, C3, comp_neb_fbm(uv4 * 0.9, 0.25 + tide2, octaves, true));

    float av = abs(VdotS); float av2 = av * av; float av4 = av2 * av2;
    nebulaFactor *= (1.0 - av4 * av4);
    float na2 = neb.a * neb.a;
    neb.a *= saturate(na2 * na2) * nebulaFactor * intensity;
    neb.rgb *= sqrtAtmColorMult;

    return max(neb.rgb * neb.a, float3(0.0));
}
