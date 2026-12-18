#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/misc/handSway.glsl

inline float2 comp_hand_sway_offset(float frameTimeCounter, int strengthLevel) {
    float mult = (strengthLevel == 1) ? 0.5 : ((strengthLevel == 2) ? 1.0 : ((strengthLevel >= 3) ? 2.0 : 0.0));
    return float2(
        mult * sin(frameTimeCounter * 0.86) / 256.0,
        mult * cos(frameTimeCounter * 1.50) / 64.0
    );
}
