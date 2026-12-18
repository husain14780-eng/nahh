package io.github.imcinq.puremetal.macshade;

import io.github.imcinq.puremetal.backend.MetalNative;
import io.github.imcinq.puremetal.lod.TerrainLodConfig;
import io.github.imcinq.puremetal.scale.ScaleConfig;
import io.github.imcinq.puremetal.visual.Shaders;
import io.github.imcinq.puremetal.visual.WaterModel;
import java.util.Locale;
import java.util.Properties;
import net.minecraft.client.GraphicsPreset;
import net.minecraft.client.Minecraft;
import net.minecraft.client.Options;

/**
 * MacShade x Vibrant Visuals x Pure Metal unified shader pack & profile controller.
 *
 * Exposes live switching for:
 *  - Custom MacShade shader packs (PURE_CLASSIC, DEFAULT_M1, VIBRANT_ULTRA, GOLDEN_RAY, CRYSTAL_SSR)
 *  - Unified performance/realism profiles (OFF, MAX_FPS, REALISTIC_BALANCED, REALISTIC_CINEMA, VIBRANT_MAX)
 *  - Water SSR ray-march quality (OFF / 48 / 64 / 96 steps wired to WaterModel.ssrProbe)
 *  - Leaf & block-edge light bloom + volumetric sun shafts (live multipliers read by AtmosModel)
 *  - Vibrant Visuals preferences & Minecraft Max Graphics preset
 */
public final class MacShadeTurbo {
    public enum Profile {
        OFF("Off (Manual)"),
        MAX_FPS("M1 Max-FPS"),
        REALISTIC_BALANCED("Realistic Balanced"),
        REALISTIC_CINEMA("Realistic Cinema"),
        VIBRANT_MAX("Vibrant Visuals Max");

        private final String label;

        Profile(final String label) {
            this.label = label;
        }

        public String label() {
            return label;
        }
    }

    public enum WaterSsr {
        OFF("Off (No SSR)", 4),
        BALANCED_48("Balanced (48 steps)", 0),
        HIGH_64("High (64 steps)", 5),
        ULTRA_96("Ultra (96 steps)", 6);

        private final String label;
        public final int probe;

        WaterSsr(final String label, final int probe) {
            this.label = label;
            this.probe = probe;
        }

        public String label() {
            return label;
        }
    }

    private static volatile Profile profile = readProfile();
    private static volatile MacShadePack shaderPack = readPack();
    private static volatile WaterSsr waterSsr = readWaterSsr();
    private static volatile boolean leafBloom = readBool("macshadeLeafBloom", true);
    private static volatile boolean vibrantVisuals = readBool("vibrantVisuals", true);
    private static volatile int vibrantIntensity = readInt("vibrantIntensity", 100, 0, 150);
    private static volatile boolean vibrantShadowSplit = readBool("vibrantShadowSplit", true);
    private static volatile boolean vibrantSkyPop = readBool("vibrantSkyPop", true);
    private static volatile boolean maxGraphics = readBool("macshadeMaxGraphics", false);

    static {
        // Apply persisted water SSR step count on startup
        WaterModel.ssrProbe = waterSsr.probe;
    }

    private MacShadeTurbo() {
    }

    private static Profile readProfile() {
        String prop = System.getProperty("macshade.profile");
        if (prop != null) {
            return parseProfile(prop);
        }
        Properties p = ScaleConfig.readProperties();
        if (p == null) {
            return Profile.OFF;
        }
        String saved = p.getProperty("macshadeProfile");
        if (saved != null) {
            return parseProfile(saved);
        }
        return Boolean.parseBoolean(p.getProperty("macshadeTurbo", "false").trim())
            ? Profile.MAX_FPS
            : Profile.OFF;
    }

    private static MacShadePack readPack() {
        String prop = System.getProperty("macshade.pack");
        if (prop != null) {
            return parsePack(prop);
        }
        Properties p = ScaleConfig.readProperties();
        if (p == null) {
            return MacShadePack.VIBRANT_ULTRA;
        }
        String saved = p.getProperty("macshadeShaderPack");
        return saved == null ? MacShadePack.VIBRANT_ULTRA : parsePack(saved);
    }

    private static WaterSsr readWaterSsr() {
        Properties p = ScaleConfig.readProperties();
        if (p == null) {
            return WaterSsr.ULTRA_96;
        }
        String saved = p.getProperty("macshadeWaterSsr");
        if (saved == null) {
            return WaterSsr.ULTRA_96;
        }
        try {
            return WaterSsr.valueOf(saved.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ignored) {
            return WaterSsr.ULTRA_96;
        }
    }

    private static boolean readBool(final String key, final boolean fallback) {
        Properties p = ScaleConfig.readProperties();
        return p == null ? fallback : Boolean.parseBoolean(p.getProperty(key, Boolean.toString(fallback)).trim());
    }

    private static int readInt(final String key, final int fallback, final int min, final int max) {
        Properties p = ScaleConfig.readProperties();
        if (p == null) {
            return fallback;
        }
        try {
            return Math.clamp(Integer.parseInt(p.getProperty(key, Integer.toString(fallback)).trim()), min, max);
        } catch (NumberFormatException ignored) {
            return fallback;
        }
    }

    private static Profile parseProfile(final String raw) {
        try {
            return Profile.valueOf(raw.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ignored) {
            return Profile.OFF;
        }
    }

    private static MacShadePack parsePack(final String raw) {
        try {
            return MacShadePack.valueOf(raw.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ignored) {
            return MacShadePack.VIBRANT_ULTRA;
        }
    }

    public static Profile profile() {
        return profile;
    }

    public static MacShadePack shaderPack() {
        return shaderPack;
    }

    public static WaterSsr waterSsr() {
        return waterSsr;
    }

    public static boolean leafBloom() {
        return leafBloom;
    }

    public static boolean vibrantVisuals() {
        return vibrantVisuals;
    }

    public static int vibrantIntensity() {
        return vibrantIntensity;
    }

    public static boolean vibrantShadowSplit() {
        return vibrantShadowSplit;
    }

    public static boolean vibrantSkyPop() {
        return vibrantSkyPop;
    }

    public static boolean maxGraphics() {
        return maxGraphics;
    }

    /** Live multiplier for volumetric sun shafts through leaves & block edges (read by AtmosModel). */
    public static double shaftBoost() {
        return leafBloom ? shaderPack.shaftBoost : 1.0;
    }

    /** Live multiplier for HDR bloom strength on foliage, sunlight, and emissive blocks (read by AtmosModel). */
    public static double bloomBoost() {
        return leafBloom ? shaderPack.bloomBoost : 1.0;
    }

    /** Live multiplier for bloom spread radius (read by AtmosModel). */
    public static double bloomRadiusBoost() {
        return leafBloom ? shaderPack.bloomRadiusBoost : 1.0;
    }

    public static void setShaderPack(final MacShadePack value) {
        if (ScaleConfig.benchLocked() || value == null) {
            return;
        }
        shaderPack = value;
        ScaleConfig.writeProperties(p -> p.setProperty("macshadeShaderPack", value.name()));
        applyShaderPack(value);
    }

    public static void setWaterSsr(final WaterSsr value) {
        if (ScaleConfig.benchLocked() || value == null) {
            return;
        }
        waterSsr = value;
        WaterModel.ssrProbe = value.probe;
        ScaleConfig.writeProperties(p -> p.setProperty("macshadeWaterSsr", value.name()));
    }

    public static void setLeafBloom(final boolean value) {
        if (ScaleConfig.benchLocked()) return;
        leafBloom = value;
        ScaleConfig.writeProperties(p -> p.setProperty("macshadeLeafBloom", Boolean.toString(value)));
    }

    public static void setVibrantVisuals(final boolean value) {
        if (ScaleConfig.benchLocked()) return;
        vibrantVisuals = value;
        ScaleConfig.writeProperties(p -> p.setProperty("vibrantVisuals", Boolean.toString(value)));
    }

    public static void setVibrantIntensity(final int value) {
        if (ScaleConfig.benchLocked()) return;
        vibrantIntensity = Math.clamp(value, 0, 150);
        ScaleConfig.writeProperties(p -> p.setProperty("vibrantIntensity", Integer.toString(vibrantIntensity)));
    }

    public static void setVibrantShadowSplit(final boolean value) {
        if (ScaleConfig.benchLocked()) return;
        vibrantShadowSplit = value;
        ScaleConfig.writeProperties(p -> p.setProperty("vibrantShadowSplit", Boolean.toString(value)));
    }

    public static void setVibrantSkyPop(final boolean value) {
        if (ScaleConfig.benchLocked()) return;
        vibrantSkyPop = value;
        ScaleConfig.writeProperties(p -> p.setProperty("vibrantSkyPop", Boolean.toString(value)));
    }

    public static void setMaxGraphics(final boolean value) {
        if (ScaleConfig.benchLocked()) return;
        maxGraphics = value;
        ScaleConfig.writeProperties(p -> p.setProperty("macshadeMaxGraphics", Boolean.toString(value)));
        if (value) {
            applyMaxGraphics();
        }
    }

    public static void setProfile(final Profile value) {
        if (ScaleConfig.benchLocked() || value == null) {
            return;
        }
        profile = value;
        ScaleConfig.writeProperties(p -> {
            p.setProperty("macshadeProfile", value.name());
            p.setProperty("macshadeTurbo", Boolean.toString(value == Profile.MAX_FPS));
        });
        if (value != Profile.OFF) {
            applyProfile(value);
        }
    }

    /** Applies a custom MacShade shader pack live across Pure Metal's real native passes. */
    public static void applyShaderPack(final MacShadePack pack) {
        if (ScaleConfig.benchLocked() || pack == null) {
            return;
        }
        Shaders.setPreset(pack.preset);
        Shaders.setToggle(Shaders.Toggle.SHADOWS, pack.shadows);
        Shaders.setToggle(Shaders.Toggle.CLOUDS, pack.clouds);
        Shaders.setToggle(Shaders.Toggle.WATER, pack.water);
        Shaders.setToggle(Shaders.Toggle.GLOW, pack.glow);
        Shaders.setWaveStrengthPercent(pack.waveStrength);
        Shaders.setColoredLightPercent(pack.coloredLight);
        setWaterSsr(pack.ssr);
        setLeafBloom(pack.leafBloom);
        setVibrantVisuals(pack.vibrantVisuals);
        setVibrantIntensity(pack.vibrantIntensity);
    }

    /** Applies all merged MacShade + Vibrant Visuals + LOD + MetalFX Temporal settings live. */
    public static void applyProfile(final Profile target) {
        if (ScaleConfig.benchLocked() || target == null || target == Profile.OFF) {
            return;
        }
        ScaleConfig.setAutoScale(false);
        ScaleConfig.setUpscaler(ScaleConfig.Upscaler.TEMPORAL);
        TerrainLodConfig.setEnabled(true);

        switch (target) {
            case MAX_FPS -> {
                ScaleConfig.setScale(30);
                TerrainLodConfig.setRatioPercent(35);
                setShaderPack(MacShadePack.DEFAULT_M1);
            }
            case REALISTIC_BALANCED -> {
                ScaleConfig.setScale(67);
                TerrainLodConfig.setRatioPercent(70);
                setShaderPack(MacShadePack.CRYSTAL_SSR);
                Shaders.setPreset(Shaders.Preset.HIGH);
                setWaterSsr(WaterSsr.BALANCED_48);
                setVibrantIntensity(75);
            }
            case REALISTIC_CINEMA -> {
                ScaleConfig.setScale(75);
                TerrainLodConfig.setRatioPercent(85);
                setShaderPack(MacShadePack.GOLDEN_RAY);
            }
            case VIBRANT_MAX -> {
                ScaleConfig.setScale(ScaleConfig.MAX_SCALE);
                TerrainLodConfig.setRatioPercent(TerrainLodConfig.MAX_RATIO);
                setShaderPack(MacShadePack.VIBRANT_ULTRA);
                setMaxGraphics(true);
            }
            case OFF -> {
            }
        }
    }

    /** Applies Minecraft's maximum visual quality settings safely without breaking compatibility. */
    public static void applyMaxGraphics() {
        try {
            Minecraft mc = Minecraft.getInstance();
            if (mc == null || mc.options == null) {
                return;
            }
            Options o = mc.options;
            o.graphicsPreset().set(GraphicsPreset.FABULOUS);
            o.ambientOcclusion().set(true);
            o.entityShadows().set(true);
            o.biomeBlendRadius().set(7);
            o.mipmapLevels().set(4);
            o.entityDistanceScaling().set(1.5);
            o.save();
        } catch (Throwable ignored) {
            // Keep running safely if an option enum differs in a future MC hotfix
        }
    }

    /** Reads macOS NSProcessInfo thermalState (0 nominal, 1 fair, 2 serious, 3 critical). */
    public static int thermalState() {
        return MetalNative.powerState();
    }
}
