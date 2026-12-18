#include <metal_stdlib>
using namespace metal;

inline float3 pm_unbound_tonemap(float3 color, float exposure, float contrast, float saturation) {
    color = max(color * exposure, float3(0.0));
    color = color / (color + float3(0.92));
    color = pow(saturate(color), float3(1.0 / 2.2));

    float luma = dot(color, float3(0.2126, 0.7152, 0.0722));
    color = mix(float3(luma), color, saturation);
    color = saturate((color - 0.5) * contrast + 0.5);
    return color;
}

inline float3 pm_unbound_vibrance(float3 color, float vibrance) {
    float maxC = max(color.r, max(color.g, color.b));
    float minC = min(color.r, min(color.g, color.b));
    float sat = maxC - minC;
    float luma = dot(color, float3(0.2126, 0.7152, 0.0722));
    float weight = (1.0 - sat) * vibrance;
    return saturate(mix(color, mix(float3(luma), color, 1.0 + weight), 0.75));
}
