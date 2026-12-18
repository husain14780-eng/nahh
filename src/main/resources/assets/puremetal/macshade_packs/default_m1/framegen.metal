#include <metal_stdlib>
using namespace metal;

// Matches MacShadeFrameGenParams in native/macshade_metal.m byte-for-byte.
struct FrameGenParams {
    float blend;  // 0.0 = previous frame, 1.0 = current frame (default 0.50)
    uint  mode;   // 0 = ultra-fast 2-tap, 1 = balanced edge-aware, 2 = quality neighborhood-clamped
};

inline half luma_h(half3 c) {
    return dot(c, half3(0.299, 0.587, 0.114));
}

// 3-mode FP16 temporal frame interpolation kernel tuned for Apple M1 unified memory.
// Dispatch with dispatchThreads:threadsPerThreadgroup: (16x8 = 4x M1 32-wide SIMD groups).
kernel void ms_framegen_interpolate(
    texture2d<half, access::read>  prevTex [[texture(0)]],
    texture2d<half, access::read>  currTex [[texture(1)]],
    texture2d<half, access::write> outTex  [[texture(2)]],
    constant FrameGenParams &p             [[buffer(0)]],
    uint2 gid                              [[thread_position_in_grid]]
) {
    const uint w = outTex.get_width();
    const uint h = outTex.get_height();
    if (gid.x >= w || gid.y >= h) {
        return;
    }

    half4 currC = currTex.read(gid);
    half4 prevC = prevTex.read(gid);
    half baseBlend = saturate(half(p.blend));

    if (p.mode == 0u) {
        // Ultra-fast 2-tap luma-adaptive blend (minimum ALU & bandwidth cost for max FPS)
        half lumaDiff = abs(luma_h(currC.rgb - prevC.rgb));
        half alpha = (lumaDiff > half(0.25)) ? half(1.0) : baseBlend;
        outTex.write(mix(prevC, currC, alpha), gid);
        return;
    }

    half lumaDiff = abs(luma_h(currC.rgb - prevC.rgb));
    // Smooth transition avoids hard popping during fast camera turns
    half motionReject = smoothstep(half(0.08), half(0.32), lumaDiff);
    half adaptiveBlend = mix(baseBlend, half(1.0), motionReject);

    if (p.mode == 1u) {
        // Balanced edge-aware interpolation
        outTex.write(mix(prevC, currC, adaptiveBlend), gid);
        return;
    }

    // Quality mode (2): cross-tap neighborhood clamping drastically reduces ghosting
    uint2 nPos = uint2(gid.x, max(gid.y, 1u) - 1u);
    uint2 sPos = uint2(gid.x, min(gid.y + 1u, h - 1u));
    uint2 wPos = uint2(max(gid.x, 1u) - 1u, gid.y);
    uint2 ePos = uint2(min(gid.x + 1u, w - 1u), gid.y);

    half3 cN = currTex.read(nPos).rgb;
    half3 cS = currTex.read(sPos).rgb;
    half3 cW = currTex.read(wPos).rgb;
    half3 cE = currTex.read(ePos).rgb;

    half3 minC = min(currC.rgb, min(min(cN, cS), min(cW, cE)));
    half3 maxC = max(currC.rgb, max(max(cN, cS), max(cW, cE)));
    half3 clampedPrev = clamp(prevC.rgb, minC, maxC);

    half3 result = mix(clampedPrev, currC.rgb, adaptiveBlend);
    outTex.write(half4(result, currC.a), gid);
}
