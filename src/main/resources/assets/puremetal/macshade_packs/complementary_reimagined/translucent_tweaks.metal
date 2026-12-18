#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/materials/materialMethods/translucentTweaks.glsl

inline void comp_translucent_tweaks(
    thread float4& color,
    thread float& fresnelM,
    thread float& reflectMult,
    float lViewPos,
    bool moreReflectiveDistantGlass
) {
    if (moreReflectiveDistantGlass) {
        float f = smoothstep(0.0, 192.0, lViewPos);
        color.a = mix(color.a, 1.0, f * 0.75);
        fresnelM = mix(fresnelM, 1.0, f * 0.25);
        reflectMult = mix(reflectMult, reflectMult / max(color.a, 1e-4), f);
    }
    float f2 = smoothstep(1.8, 0.3, lViewPos);
    reflectMult = mix(reflectMult, 0.0, f2);
    float f3 = smoothstep(4.0, 0.5, lViewPos);
    color.a = mix(color.a, color.a * color.a, f3 * 0.5);
}
