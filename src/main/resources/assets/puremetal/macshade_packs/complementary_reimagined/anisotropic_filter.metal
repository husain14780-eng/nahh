#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/anisotropicFiltering.glsl
// Original GLSL licensed under Mozilla Public License 2.0.

inline float4 comp_texture_af(
    texture2d<float> tex,
    sampler linClamp,
    float2 uv,
    float4 spriteBounds,
    float2 midCoord,
    float lod,
    int afSamples
) {
    float2 dx = dfdx(uv);
    float2 dy = dfdy(uv);
    float det = dx.x * dy.y - dx.y * dy.x;
    if (abs(det) < 1e-8) return tex.sample(linClamp, uv, level(lod));

    float2x2 invJ = float2x2(float2(dy.y, -dx.y), float2(-dy.x, dx.x)) * (1.0 / det);
    float2x2 J = transpose(invJ) * invJ;

    float d = J[0][0] * J[1][1] - J[0][1] * J[1][0];
    float t = J[0][0] + J[1][1];
    float disc = sqrt(abs(t * t - 4.001 * d));
    float V = max((t - disc) * 0.5, 1e-6);
    float M = rsqrt(V);
    float2 axis = M * normalize(float2(-J[0][1], J[0][0] - V) + float2(1e-7, 0.0));

    float4 bounds = mix(spriteBounds, float4(midCoord, midCoord), 0.0001);
    float count = float(max(afSamples, 2));
    float halfN = count * 0.5;
    float2 stepUV = axis / count;

    float4 filtered = float4(0.0);
    float totalAlpha = 0.0;
    for (float i = -halfN + 0.5; i < halfN; i += 1.0) {
        float2 suv = clamp(uv + stepUV * i, bounds.xy, bounds.zw);
        float4 s = tex.sample(linClamp, suv, level(lod));
        s.a = sqrt(max(s.a, 0.0));
        float ma = max(s.a, 1e-5);
        totalAlpha += ma;
        filtered.rgb += s.rgb * ma;
        filtered.a += s.a;
    }
    filtered.rgb /= max(totalAlpha, 1e-5);
    filtered.a /= count;
    return filtered;
}
