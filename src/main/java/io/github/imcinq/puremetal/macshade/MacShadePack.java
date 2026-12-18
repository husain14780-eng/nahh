package io.github.imcinq.puremetal.macshade;

import io.github.imcinq.puremetal.visual.Shaders;

/**
 * Built-in custom MacShade shader packs bundled under assets/puremetal/macshade_packs/.
 * Each pack maps cleanly onto Pure Metal's real native Metal 3/4 passes (voxel sun shadows,
 * cloud shadows, volumetric light shafts through leaves, HDR bloom, full-res water SSR,
 * colored block light, and Vibrant Visuals + ACES filmic grading).
 */
public enum MacShadePack {
    PURE_CLASSIC(
        "pure_classic",
        "Pure Metal Stock",
        "Default Pure Metal shader tuning with no extra MacShade boost.",
        Shaders.Preset.HIGH, true, true, true, true, 100, 60,
        MacShadeTurbo.WaterSsr.BALANCED_48, false, 1.0, 1.0, 1.0, false, 75
    ),
    DEFAULT_M1(
        "default_m1",
        "MacShade M1 Max-FPS",
        "Lightweight MacBook Air M1 tuning: fast shadows off, low bloom, maximum frame rate.",
        Shaders.Preset.LOW, false, false, false, false, 60, 0,
        MacShadeTurbo.WaterSsr.OFF, false, 0.0, 0.0, 1.0, false, 0
    ),
    VIBRANT_ULTRA(
        "vibrant_ultra",
        "MacShade Vibrant Ultra",
        "Full realism: voxel shadows on every block/entity/leaf, strong light bloom through leaves & block edges, full-res 96-step water SSR, Vibrant Visuals.",
        Shaders.Preset.ULTRA, true, true, true, true, 130, 100,
        MacShadeTurbo.WaterSsr.ULTRA_96, true, 1.85, 1.65, 1.25, true, 125
    ),
    GOLDEN_RAY(
        "golden_ray",
        "MacShade Golden Hour Rays",
        "Cinematic sunset mood: dramatic sun shafts & bloom leaking through foliage and block edges, warm colored light, 64-step water SSR.",
        Shaders.Preset.ULTRA, true, true, true, true, 120, 95,
        MacShadeTurbo.WaterSsr.HIGH_64, true, 2.35, 1.90, 1.35, true, 115
    ),
    CRYSTAL_SSR(
        "crystal_ssr",
        "MacShade Crystal Water SSR",
        "Ultra-crisp full-resolution 96-step screen-space water reflections, clear natural daylight, balanced shadows and foliage bloom.",
        Shaders.Preset.ULTRA, true, true, true, true, 110, 75,
        MacShadeTurbo.WaterSsr.ULTRA_96, true, 1.40, 1.30, 1.15, true, 95
    );

    public final String id;
    public final String label;
    public final String description;
    public final Shaders.Preset preset;
    public final boolean shadows;
    public final boolean clouds;
    public final boolean water;
    public final boolean glow;
    public final int waveStrength;
    public final int coloredLight;
    public final MacShadeTurbo.WaterSsr ssr;
    public final boolean leafBloom;
    public final double shaftBoost;
    public final double bloomBoost;
    public final double bloomRadiusBoost;
    public final boolean vibrantVisuals;
    public final int vibrantIntensity;

    MacShadePack(
        final String id,
        final String label,
        final String description,
        final Shaders.Preset preset,
        final boolean shadows,
        final boolean clouds,
        final boolean water,
        final boolean glow,
        final int waveStrength,
        final int coloredLight,
        final MacShadeTurbo.WaterSsr ssr,
        final boolean leafBloom,
        final double shaftBoost,
        final double bloomBoost,
        final double bloomRadiusBoost,
        final boolean vibrantVisuals,
        final int vibrantIntensity
    ) {
        this.id = id;
        this.label = label;
        this.description = description;
        this.preset = preset;
        this.shadows = shadows;
        this.clouds = clouds;
        this.water = water;
        this.glow = glow;
        this.waveStrength = waveStrength;
        this.coloredLight = coloredLight;
        this.ssr = ssr;
        this.leafBloom = leafBloom;
        this.shaftBoost = shaftBoost;
        this.bloomBoost = bloomBoost;
        this.bloomRadiusBoost = bloomRadiusBoost;
        this.vibrantVisuals = vibrantVisuals;
        this.vibrantIntensity = vibrantIntensity;
    }

    public String label() {
        return label;
    }

    public String description() {
        return description;
    }
}
