#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined / Unbound: shaders/lib/antialiasing/fxaa.glsl (FXAA 3.11)

inline float comp_luma(float3 c) {
    return dot(c, float3(0.2126, 0.7152, 0.0722));
}

inline float3 comp_fxaa311(float2 uv, float2 invView, texture2d<float> colorTex, sampler linClamp) {
    constexpr float edgeThresholdMin = 0.03125;
    constexpr float edgeThresholdMax = 0.0625;
    constexpr float subpixelQuality  = 0.75;

    float3 rgbM = colorTex.sample(linClamp, uv).rgb;
    float lM = comp_luma(rgbM);
    float lD = comp_luma(colorTex.sample(linClamp, uv + float2( 0.0, -invView.y)).rgb);
    float lU = comp_luma(colorTex.sample(linClamp, uv + float2( 0.0,  invView.y)).rgb);
    float lL = comp_luma(colorTex.sample(linClamp, uv + float2(-invView.x,  0.0)).rgb);
    float lR = comp_luma(colorTex.sample(linClamp, uv + float2( invView.x,  0.0)).rgb);

    float lMin = min(lM, min(min(lD, lU), min(lL, lR)));
    float lMax = max(lM, max(max(lD, lU), max(lL, lR)));
    float lRange = lMax - lMin;
    if (lRange <= max(edgeThresholdMin, lMax * edgeThresholdMax)) return rgbM;

    float lDL = comp_luma(colorTex.sample(linClamp, uv + float2(-invView.x, -invView.y)).rgb);
    float lUR = comp_luma(colorTex.sample(linClamp, uv + float2( invView.x,  invView.y)).rgb);
    float lUL = comp_luma(colorTex.sample(linClamp, uv + float2(-invView.x,  invView.y)).rgb);
    float lDR = comp_luma(colorTex.sample(linClamp, uv + float2( invView.x, -invView.y)).rgb);

    float edgeH = abs(-2.0 * lL + (lDL + lUL)) + abs(-2.0 * lM + (lD + lU)) * 2.0 + abs(-2.0 * lR + (lDR + lUR));
    float edgeV = abs(-2.0 * lU + (lUR + lUL)) + abs(-2.0 * lM + (lL + lR)) * 2.0 + abs(-2.0 * lD + (lDL + lDR));
    bool isH = edgeH >= edgeV;

    float sub = abs(((lD + lU + lL + lR) * 2.0 + (lDL + lUR + lUL + lDR)) * (1.0 / 12.0) - lM);
    sub = saturate(sub / max(lRange, 1e-4));
    float blend = sub * sub * (3.0 - 2.0 * sub);
    blend = blend * blend * subpixelQuality;

    float l1 = isH ? lD : lL;
    float l2 = isH ? lU : lR;
    float stepLen = isH ? invView.y : invView.x;
    if (abs(l1 - lM) >= abs(l2 - lM)) stepLen = -stepLen;

    float2 sampleUV = uv;
    if (isH) sampleUV.y += stepLen * blend;
    else     sampleUV.x += stepLen * blend;
    return colorTex.sample(linClamp, sampleUV).rgb;
}
