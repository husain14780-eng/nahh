#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Reimagined: lib/colors/moonPhaseInfluence.glsl
inline float cr_moon_phase_influence(int moonPhase, float sunVisibility2, float darkVal, float partialVal, float fullVal) {
    float f = abs(float(moonPhase) - 4.0) * 0.25;
    float halfCheck = step(0.5, f);
    float firstHalf = mix(darkVal, partialVal, smoothstep(0.0, 0.5, f));
    float secondHalf = mix(partialVal, fullVal, smoothstep(0.5, 1.0, f));
    float factor = mix(firstHalf, secondHalf, halfCheck);
    return mix(1.0, factor, 1.0 - sunVisibility2);
}
