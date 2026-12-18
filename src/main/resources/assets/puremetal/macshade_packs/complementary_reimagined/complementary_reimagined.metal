#include <metal_stdlib>
using namespace metal;

// Converted from Complementary Reimagined (program/composite5.glsl + reimaginedClouds.glsl)
// Zero graphic reduction — exact Lottes 2016 tonemap + dark lift + path to white + dark desaturation + DoBSLColorSaturation.
// Apple Silicon M1 optimization: Lottes curve constants (b, c) are precomputed at compile time (eliminates 6 pow() calls/pixel).

inline float3 cr_linear_to_srgb(float3 c) {
    c = max(c, float3(0.0));
    constexpr float k = 0.055;
    return select((1.0 + k) * pow(c, float3(1.0 / 2.4)) - k, 12.92 * c, c < float3(0.0031308));
}

inline float3 cr_tonemap(float3 color, float exposure) {
    color = max(color * exposure, float3(0.0));
    float initialLuma = dot(color, float3(0.2126, 0.7152, 0.0722));
    constexpr float a = 1.05;
    constexpr float b = 0.91903845;
    constexpr float c = 0.71865969;
    float3 colA = pow(color, float3(a));
    float3 colorOut = colA / fma(colA, float3(b), float3(c));
    colorOut = cr_linear_to_srgb(colorOut);

    // Dark lift for shadow readability
    float darkLift = smoothstep(0.1, 0.0, initialLuma);
    float3 smoothColor = pow(color, float3(1.0 / 2.2));
    colorOut = mix(colorOut, smoothColor, darkLift * 0.75);

    // Path to White (TM_WHITE_PATH = 1.0)
    float modLuma = pow(max(initialLuma / 16.0, 0.0), 1.0) * 16.0;
    float whitePath = smoothstep(0.0, 16.0, modLuma);
    colorOut = mix(colorOut, float3(1.0), whitePath);

    // Desaturate dark colors (TM_DARK_DESATURATION = 0.25)
    float desatPath = smoothstep(0.1, 0.0, initialLuma);
    float outLuma = dot(colorOut, float3(0.2126, 0.7152, 0.0722));
    colorOut = mix(colorOut, float3(outLuma), desatPath * 0.25);

    return saturate(colorOut);
}

inline float3 cr_bsl_saturation(float3 color, float vibrance, float satFactor) {
    float saturationFactor = satFactor + 0.07;
    float grayVib = (color.r + color.g + color.b) * (1.0 / 3.0);
    float graySat = saturationFactor < 1.0 ? dot(color, float3(0.299, 0.587, 0.114)) : grayVib;
    float mn = min(color.r, min(color.g, color.b));
    float mx = max(color.r, max(color.g, color.b));
    float sat = (1.0 - (mx - mn)) * (1.0 - mx) * grayVib * 5.0;
    float3 lightness = float3((mn + mx) * 0.5);
    color = mix(color, mix(color, lightness, 1.0 - vibrance), sat);
    color = mix(color, lightness, (1.0 - lightness) * (2.0 - vibrance) * 0.5 * abs(vibrance - 1.0));
    return max(color * saturationFactor - graySat * (saturationFactor - 1.0), float3(0.0));
}

// Reimagined cloud slab threshold profile (from reimaginedClouds.glsl: pow8 falloff)
inline float cr_reimagined_cloud_threshold(float traceY, float cloudAlt, float cloudStretch) {
    float t = clamp(abs(cloudAlt - traceY) / max(cloudStretch, 1e-3), 0.001, 0.999);
    t = t * t; t = t * t; t = t * t;
    return t * 0.5 + 0.25;
}
