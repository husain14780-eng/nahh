#include <metal_stdlib>
using namespace metal;

// MacShade realistic terrain shading reference (FP16, unified with Pure Metal voxel shadows & ACES).
inline half3 macshade_aces_filmic(half3 x) {
    return saturate((x * fma(half(2.51h), x, half(0.03h))) / fma(x, fma(half(2.43h), x, half(0.59h)), half(0.14h)));
}

inline half3 macshade_vibrant_grade(half3 color, half intensity) {
    half luma = dot(color, half3(0.2126h, 0.7152h, 0.0722h));
    half mx = max(color.r, max(color.g, color.b));
    half mn = min(color.r, min(color.g, color.b));
    half sat = (mx - mn) / max(mx, half(1e-3h));
    half3 boosted = max(mix(half3(luma), color, half(1.0h) + intensity * half(0.32h) * (half(1.0h) - sat)), half3(0.0h));
    half hi = smoothstep(half(0.32h), half(0.90h), luma);
    half lo = half(1.0h) - smoothstep(half(0.03h), half(0.38h), luma);
    boosted *= mix(half3(1.0h), half3(1.05h, 1.015h, 0.94h), hi * intensity * half(0.55h));
    boosted *= mix(half3(1.0h), half3(0.94h, 0.985h, 1.06h), lo * intensity * half(0.42h));
    half3 scurve = boosted * boosted * (half(3.0h) - half(2.0h) * boosted);
    return macshade_aces_filmic(mix(boosted, scurve, intensity * half(0.14h)));
}
