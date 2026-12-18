#include <metal_stdlib>
using namespace metal;

// MacShade custom foliage translucency & block-edge light bloom helper (Apple Metal FP16).
inline half3 macshade_leaf_edge_bloom(half3 color, half3 sunDir, half3 viewDir, half3 normal, half leafMask, half strength) {
    half backScatter = pow(saturate(dot(viewDir, -sunDir)), half(4.0h));
    half rim = pow(half(1.0h) - saturate(dot(normal, -viewDir)), half(3.0h));
    half3 warmSun = half3(1.12h, 0.96h, 0.72h);
    half foliageGlow = leafMask * backScatter * strength * half(0.55h);
    half edgeBloom = rim * saturate(dot(normal, sunDir) + half(0.35h)) * strength * half(0.28h);
    return max(color + warmSun * (foliageGlow + edgeBloom), half3(0.0h));
}
