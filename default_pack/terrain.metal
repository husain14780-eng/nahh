#include <metal_stdlib>
using namespace metal;

// Matches MacShadeUniforms in native/macshade_metal.m byte-for-byte (80 bytes, 16-byte aligned).
// Sun vector, sky tint, sun tint, and fog linear params are pre-computed on CPU once per tick.
struct FrameUniforms {
    float timeSec;
    float sunDirX, sunDirY, sunDirZ;
    float skyR, skyG, skyB, _p0;
    float sunR, sunG, sunB, _p1;
    float exposure;
    float lodStartDist;
    float fogInvRange;
    float fogBias;
    float fogStrength;
    float frameGenBlend;
    uint  flags;
    uint  _p2;
};

// Matches the MTLVertexDescriptor configured in macshade_compile_pipelines() (vertex buffer slot 2):
//   attr 0: float3 position  (offset  0)
//   attr 1: float2 uv        (offset 16)
//   attr 2: half4  color     (offset 24)
//   attr 3: half3  normal    (offset 32)
//   attr 4: uint   blockTag  (offset 40)
//   stride: 48 bytes (slot 0 = FrameUniforms, slot 1 = viewProj, slot 2 = VertexIn)
struct VertexIn {
    float3 position [[attribute(0)]];
    float2 uv       [[attribute(1)]];
    half4  color    [[attribute(2)]];
    half3  normal   [[attribute(3)]];
    uint   blockTag [[attribute(4)]]; // 0 = solid, 1 = foliage, 2 = water
};

struct VertexOut {
    float4 clipPos  [[position]];
    float2 uv;
    half4  color;
    half3  normal;
    float  viewDist;
    uint   blockTag;
};

constant uint FLAG_FAST_FOG       = 1u << 0;
constant uint FLAG_WAVING_FOLIAGE = 1u << 1;
constant uint FLAG_WATER_FRESNEL  = 1u << 2;
constant uint FLAG_LOD_ENABLED    = 1u << 4;

// FP16 branchless ACES-like tone map (2x ALU throughput on Apple M1 GPU)
inline half3 fast_aces_h(half3 x) {
    return saturate((x * fma(half(2.51), x, half(0.03))) / fma(x, fma(half(2.43), x, half(0.59)), half(0.14)));
}

inline half3 shade_terrain_h(
    VertexOut in,
    constant FrameUniforms &u,
    half3 albedo
) {
    half3 skyTint = half3(u.skyR, u.skyG, u.skyB);
    half3 color;

    if ((u.flags & FLAG_LOD_ENABLED) && (in.viewDist >= u.lodStartDist)) {
        // Fast LOD shading past 5 chunks (80 blocks): minimal MADs, zero Fresnel/wave math
        half ndl = max(in.normal.y, half(0.25));
        color = albedo * mix(half3(0.42, 0.45, 0.52), skyTint * half(0.95), ndl * half(0.65));
    } else {
        half3 sunDir = half3(u.sunDirX, u.sunDirY, u.sunDirZ);
        half ndl = max(dot(in.normal, sunDir), half(0.0));
        half hemi = fma(in.normal.y, half(0.5), half(0.5));
        half3 sunTint = half3(u.sunR, u.sunG, u.sunB);

        half3 ambient = mix(half3(0.32, 0.35, 0.42), skyTint * half(0.55), hemi);
        half3 light = fma(sunTint, half3(ndl), ambient);
        color = albedo * light;

        if ((u.flags & FLAG_WATER_FRESNEL) && in.blockTag == 2u) {
            float waveArg = fma(u.timeSec, 2.4f, in.clipPos.x * 0.02f);
            half shimmer = fma(half(0.05), half(fast::sin(waveArg)), half(0.04));
            color = mix(color, skyTint * half(0.92), saturate(half(0.28) + shimmer));
        }
    }

    // Single-MAD linear fog (zero smoothstep polynomial)
    if (u.flags & FLAG_FAST_FOG) {
        half fogFactor = saturate(half(fma(in.viewDist, u.fogInvRange, u.fogBias))) * half(u.fogStrength);
        color = mix(color, skyTint * half(0.88), fogFactor);
    }

    return fast_aces_h(color * half(u.exposure));
}

vertex VertexOut ms_terrain_vert(
    VertexIn in [[stage_in]],
    constant FrameUniforms &u [[buffer(0)]],
    constant float4x4 &viewProj [[buffer(1)]]
) {
    float3 pos = in.position;
    float4 clip = viewProj * float4(pos, 1.0f);
    float dist = clip.w;

    // Animate foliage/water only inside the active LOD threshold
    if ((!(u.flags & FLAG_LOD_ENABLED) || (dist < u.lodStartDist)) && in.blockTag != 0u) {
        if ((u.flags & FLAG_WAVING_FOLIAGE) && in.blockTag == 1u) {
            float phase = fma(u.timeSec, 1.9f, fma(pos.x, 0.45f, pos.z * 0.35f));
            pos.x += fast::sin(phase) * 0.045f;
            pos.z += fast::cos(phase * 0.85f) * 0.03f;
            clip = viewProj * float4(pos, 1.0f);
        } else if ((u.flags & FLAG_WATER_FRESNEL) && in.blockTag == 2u) {
            float phase = fma(u.timeSec, 2.1f, fma(pos.x, 0.6f, pos.z * 0.5f));
            pos.y += fast::sin(phase) * 0.025f;
            clip = viewProj * float4(pos, 1.0f);
        }
    }

    VertexOut out;
    out.clipPos  = clip;
    out.uv       = in.uv;
    out.color    = in.color;
    out.normal   = half3(normalize(float3(in.normal)));
    out.viewDist = dist;
    out.blockTag = in.blockTag;
    return out;
}

// OPAQUE PASS: [[early_fragment_tests]] + NO discard_fragment() = full Apple M1 HSR early-Z speedup.
[[early_fragment_tests]]
fragment half4 ms_terrain_opaque_frag(
    VertexOut in [[stage_in]],
    constant FrameUniforms &u [[buffer(0)]],
    texture2d<half> atlas [[texture(0)]],
    sampler linearSamp [[sampler(0)]]
) {
    half3 albedo = atlas.sample(linearSamp, in.uv).rgb * in.color.rgb;
    return half4(shade_terrain_h(in, u, albedo), half(1.0));
}

// CUTOUT/WATER PASS: Used only for leaves, tall grass, glass, and water.
fragment half4 ms_terrain_cutout_frag(
    VertexOut in [[stage_in]],
    constant FrameUniforms &u [[buffer(0)]],
    texture2d<half> atlas [[texture(0)]],
    sampler linearSamp [[sampler(0)]]
) {
    half4 tex = atlas.sample(linearSamp, in.uv);
    if (tex.a < half(0.05)) {
        discard_fragment();
    }
    half3 albedo = tex.rgb * in.color.rgb;
    return half4(shade_terrain_h(in, u, albedo), tex.a * in.color.a);
}
