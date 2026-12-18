#include <metal_stdlib>
using namespace metal;

// Rewritten from Complementary Unbound: lib/colors/cloudColors.glsl
struct CRCloudPalette {
    float3 ambient;
    float3 light;
    float3 rain;
};

inline CRCloudPalette cr_eval_cloud_colors(
    float3 dayMidSky,
    float3 dayUpSky,
    float3 nightMidSky,
    float3 lightColor,
    float3 ambientColor,
    float sunFactor,
    float sunVisibility2,
    float noonFactor,
    float rainFactor,
    bool unbound
) {
    CRCloudPalette out;
    out.rain = mix(nightMidSky, dayMidSky * 0.875 + 0.375 * dayUpSky, sunFactor);
    out.ambient = mix(ambientColor * (sunVisibility2 * (0.55 + float3(0.2, 0.1, 0.0) * noonFactor) + 0.35), out.rain * 0.5, rainFactor);
    float3 unboundTint = unbound ? float3(0.1, -0.1, -0.3) * noonFactor : float3(0.0);
    out.light = mix(lightColor * (1.3 + unboundTint), out.rain * 0.45, noonFactor * rainFactor);
    return out;
}
