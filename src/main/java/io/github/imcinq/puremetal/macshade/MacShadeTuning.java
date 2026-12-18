package io.github.imcinq.puremetal.macshade;

import io.github.imcinq.puremetal.scale.ScaleConfig;
import io.github.imcinq.puremetal.visual.Shaders;
import java.util.Locale;
import java.util.Properties;

/**
 * Full live customization controls for MacShade x Pure Metal:
 *  - Cloud Engine selector (MINECRAFT_VANILLA, PURE_METAL, MACSHADE_HYPER, OFF)
 *  - Cloud shape sliders (coverage, thickness, wind speed, shadow strength)
 *  - Complete shadow sliders (softness/penumbra, darkness/floor, contact shadows, canopy/leaf lift, ground bounce, direct sun intensity)
 *  - Bloom & light shaft sliders (leaf/edge shafts, bloom strength, bloom radius)
 *
 * Every slider reads live inside CloudModel, SunPass, SunModel, AtmosModel, and ShaderPasses
 * with zero JNI changes required.
 */
public final class MacShadeTuning {
    public enum ShaderEngine {
        PURE_METAL("Pure Metal Shader"),
        MACSHADE_ORIGINAL("MacShade Original (Custom)"),
        COMPLEMENTARY_REIMAGINED("Complementary Reimagined (Metal)");

        private final String label;

        ShaderEngine(final String label) {
            this.label = label;
        }

        public String label() {
            return label;
        }
    }

    public enum CloudMode {
        MINECRAFT_VANILLA("Minecraft Vanilla"),
        PURE_METAL("Pure Metal Volumetric"),
        MACSHADE_HYPER("MacShade Voxel Cubes"),
        UNBOUND_CLOUDS("Complementary Unbound Clouds"),
        OFF("Off");

        private final String label;

        CloudMode(final String label) {
            this.label = label;
        }

        public String label() {
            return label;
        }
    }

    // --- Shader Engine ---
    private static volatile ShaderEngine shaderEngine = readShaderEngine();

    // --- Clouds ---
    private static volatile CloudMode cloudMode = readCloudMode();
    private static volatile int cloudCoverage = readInt("macCloudCoverage", 100, 20, 200);
    private static volatile int cloudThickness = readInt("macCloudThickness", 100, 30, 250);
    private static volatile int cloudWindSpeed = readInt("macCloudWindSpeed", 100, 0, 300);
    private static volatile int cloudShadowStrength = readInt("macCloudShadowStrength", 100, 0, 200);
    private static volatile int cloudCubeSize = readInt("macCloudCubeSize", 24, 8, 64);

    // --- Shadows & Lighting ---
    private static volatile int shadowSoftness = readInt("macShadowSoftness", 100, 0, 300);
    private static volatile int shadowDarkness = readInt("macShadowDarkness", 100, 0, 100);
    private static volatile int contactShadowStrength = readInt("macContactShadowStrength", 100, 0, 200);
    private static volatile int canopyShadowLift = readInt("macCanopyShadowLift", 100, 0, 200);
    private static volatile int groundBounce = readInt("macGroundBounce", 100, 0, 250);
    private static volatile int sunIntensity = readInt("macSunIntensity", 100, 50, 200);

    // --- Bloom & Light Shafts ---
    private static volatile int shaftStrength = readInt("macShaftStrength", 100, 0, 300);
    private static volatile int bloomStrength = readInt("macBloomStrength", 100, 0, 300);
    private static volatile int bloomRadius = readInt("macBloomRadius", 100, 50, 160);
    private static volatile int bloomEmissive = readInt("macBloomEmissive", 100, 0, 250);
    private static volatile int bloomHdr = readInt("macBloomHdr", 100, 0, 250);

    // --- Water & SSR ---
    private static volatile boolean waterSsrFullRes = readBool("macWaterSsrFullRes", true);
    private static volatile int waterSsrDistance = readInt("macWaterSsrDistance", 96, 32, 192);
    private static volatile int waterWaveHeight = readInt("macWaterWaveHeight", 100, 0, 250);
    private static volatile int waterWaveSpeed = readInt("macWaterWaveSpeed", 100, 0, 300);
    private static volatile int waterClarity = readInt("macWaterClarity", 100, 20, 250);
    private static volatile int waterRefraction = readInt("macWaterRefraction", 100, 0, 250);
    private static volatile int waterGlint = readInt("macWaterGlint", 100, 0, 250);

    // --- Smart Vision Culling & Ray Limits ---
    private static volatile boolean visionCulling = readBool("macVisionCulling", true);
    private static volatile int cloudMaxDistance = readInt("macCloudMaxDistance", 4500, 1500, 9000);

    // --- Original MacShade Features (M1 Air 17/15/5c LOD + Thermal Auto-LOD + Feature Flags) ---
    private static volatile boolean enforceM1Distances = readBool("macEnforceDistances", false);
    private static volatile int renderDistanceChunks = readInt("macRenderDistanceChunks", 17, 2, 32);
    private static volatile int simulationDistanceChunks = readInt("macSimulationDistanceChunks", 15, 5, 32);
    private static volatile int lodStartChunks = readInt("macLodStartChunks", 5, 2, 32);
    private static volatile boolean thermalAutoLod = readBool("macThermalAutoLod", true);
    private static volatile int thermalLodStartChunks = readInt("macThermalLodStartChunks", 3, 2, 16);
    private static volatile boolean fastFog = readBool("macFastFog", true);
    private static volatile boolean wavingFoliage = readBool("macWavingFoliage", true);
    private static volatile boolean waterFresnel = readBool("macWaterFresnel", true);
    private static volatile int warmth = readInt("macWarmth", 14, 0, 40);
    private static volatile int exposure = readInt("macExposure", 105, 60, 160);
    private static volatile boolean enableFrameGen = readBool("macEnableFrameGen", true);
    private static volatile int frameGenBlend = readInt("macFrameGenBlend", 50, 0, 100);

    // --- Complementary Unbound Settings (persisted pack preferences) ---
    public enum AuroraStyle {
        OFF("Off"),
        REIMAGINED("Reimagined (Blocky)"),
        UNBOUND("Unbound (Smooth)");
        private final String label;
        AuroraStyle(final String label) { this.label = label; }
        public String label() { return label; }
    }

    public enum RainbowMode {
        OFF("Off"),
        AFTER_RAIN("After Rain"),
        ALWAYS("Always");
        private final String label;
        RainbowMode(final String label) { this.label = label; }
        public String label() { return label; }
    }

    private static volatile int compTonemapContrast = readInt("compTonemapContrast", 105, 80, 140);
    private static volatile int compSaturation = readInt("compSaturation", 100, 0, 200);
    private static volatile int compCaveLift = readInt("compCaveLift", 100, 0, 200);
    private static volatile AuroraStyle compAuroraStyle = parseEnum(readString("compAuroraStyle"), AuroraStyle.UNBOUND);
    private static volatile boolean compNightNebula = readBool("compNightNebula", true);
    private static volatile int compNebulaIntensity = readInt("compNebulaIntensity", 100, 0, 200);
    private static volatile int compStarAmount = readInt("compStarAmount", 2, 0, 4);
    private static volatile RainbowMode compRainbowMode = parseEnum(readString("compRainbowMode"), RainbowMode.AFTER_RAIN);
    private static volatile int compBloomFog = readInt("compBloomFog", 100, 0, 200);
    private static volatile int compLensFlare = readInt("compLensFlare", 100, 0, 200);
    private static volatile boolean compRainPuddles = readBool("compRainPuddles", true);
    private static volatile int compHandSway = readInt("compHandSway", 1, 0, 3);
    private static volatile boolean compWorldOutline = readBool("compWorldOutline", false);
    private static volatile boolean compDarkOutline = readBool("compDarkOutline", false);
    private static volatile int compChromaticAberration = readInt("compChromaticAberration", 0, 0, 100);
    private static volatile int compVignette = readInt("compVignette", 20, 0, 100);
    private static volatile int compMotionBlur = readInt("compMotionBlur", 0, 0, 100);
    private static volatile boolean compSnowyWorld = readBool("compSnowyWorld", false);

    private MacShadeTuning() {
    }

    private static ShaderEngine readShaderEngine() {
        Properties p = ScaleConfig.readProperties();
        if (p == null) {
            return ShaderEngine.MACSHADE_ORIGINAL;
        }
        String raw = p.getProperty("macShaderEngine");
        if (raw == null) {
            return ShaderEngine.MACSHADE_ORIGINAL;
        }
        try {
            return ShaderEngine.valueOf(raw.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ignored) {
            return ShaderEngine.MACSHADE_ORIGINAL;
        }
    }

    public static ShaderEngine shaderEngine() {
        return shaderEngine;
    }

    public static void setShaderEngine(final ShaderEngine value) {
        if (ScaleConfig.benchLocked() || value == null) return;
        shaderEngine = value;
        ScaleConfig.writeProperties(p -> p.setProperty("macShaderEngine", value.name()));
    }

    private static CloudMode readCloudMode() {
        Properties p = ScaleConfig.readProperties();
        if (p == null) {
            return CloudMode.MACSHADE_HYPER;
        }
        String raw = p.getProperty("macCloudMode");
        if (raw == null) {
            return CloudMode.MACSHADE_HYPER;
        }
        try {
            return CloudMode.valueOf(raw.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ignored) {
            return CloudMode.MACSHADE_HYPER;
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

    private static void saveInt(final String key, final int value) {
        ScaleConfig.writeProperties(p -> p.setProperty(key, Integer.toString(value)));
    }

    // --- Cloud getters/setters ---
    public static CloudMode cloudMode() {
        return cloudMode;
    }

    public static void setCloudMode(final CloudMode value) {
        if (ScaleConfig.benchLocked() || value == null) return;
        cloudMode = value;
        ScaleConfig.writeProperties(p -> p.setProperty("macCloudMode", value.name()));
        if (value == CloudMode.OFF || value == CloudMode.MINECRAFT_VANILLA) {
            Shaders.setToggle(Shaders.Toggle.CLOUDS, false);
        } else {
            Shaders.Preset cur = Shaders.preset();
            if (cur == Shaders.Preset.OFF || cur == Shaders.Preset.LOW) {
                Shaders.setPreset(Shaders.Preset.HIGH);
            }
            Shaders.setToggle(Shaders.Toggle.CLOUDS, true);
        }
    }

    /** True when Pure Metal's volumetric cloud shader should draw (false lets Minecraft's own clouds render). */
    public static boolean useVolumetricClouds() {
        return cloudMode == CloudMode.PURE_METAL || cloudMode == CloudMode.MACSHADE_HYPER || cloudMode == CloudMode.UNBOUND_CLOUDS;
    }

    public static int cloudCoverage() { return cloudCoverage; }
    public static void setCloudCoverage(final int v) {
        if (ScaleConfig.benchLocked()) return;
        cloudCoverage = Math.clamp(v, 20, 200);
        saveInt("macCloudCoverage", cloudCoverage);
    }

    public static int cloudThickness() { return cloudThickness; }
    public static void setCloudThickness(final int v) {
        if (ScaleConfig.benchLocked()) return;
        cloudThickness = Math.clamp(v, 30, 250);
        saveInt("macCloudThickness", cloudThickness);
    }

    public static int cloudWindSpeed() { return cloudWindSpeed; }
    public static void setCloudWindSpeed(final int v) {
        if (ScaleConfig.benchLocked()) return;
        cloudWindSpeed = Math.clamp(v, 0, 300);
        saveInt("macCloudWindSpeed", cloudWindSpeed);
    }

    public static int cloudShadowStrength() { return cloudShadowStrength; }
    public static void setCloudShadowStrength(final int v) {
        if (ScaleConfig.benchLocked()) return;
        cloudShadowStrength = Math.clamp(v, 0, 200);
        saveInt("macCloudShadowStrength", cloudShadowStrength);
    }

    // Effective cloud multipliers (MacShade Hyper-Cumulus gives dramatic layered clouds out of the box)
    public static double effectiveCloudCoverageMul() {
        double base = cloudMode == CloudMode.UNBOUND_CLOUDS ? 1.24 : (cloudMode == CloudMode.MACSHADE_HYPER ? 1.32 : 1.0);
        return base * (cloudCoverage / 100.0);
    }

    public static double effectiveCloudThicknessMul() {
        double base = cloudMode == CloudMode.UNBOUND_CLOUDS ? 1.85 : (cloudMode == CloudMode.MACSHADE_HYPER ? 1.55 : 1.0);
        return base * (cloudThickness / 100.0);
    }

    public static double effectiveCloudDensityMul() {
        return cloudMode == CloudMode.MACSHADE_HYPER ? 1.35 : 1.0;
    }

    public static double effectiveCloudWindMul() {
        double base = cloudMode == CloudMode.MACSHADE_HYPER ? 1.40 : 1.0;
        return base * (cloudWindSpeed / 100.0);
    }

    public static int cloudCubeSize() { return cloudCubeSize; }
    public static void setCloudCubeSize(final int v) {
        if (ScaleConfig.benchLocked()) return;
        cloudCubeSize = Math.clamp(v, 8, 64);
        saveInt("macCloudCubeSize", cloudCubeSize);
    }

    /** Cube size in blocks passed to native cl_density (cam.w): > 0 enables MacShade 3D Voxel-Cube clouds. */
    public static double effectiveCloudCubeSize() {
        return cloudMode == CloudMode.MACSHADE_HYPER ? (double) cloudCubeSize : (cloudMode == CloudMode.UNBOUND_CLOUDS ? -1.0 : 0.0);
    }

    public static double effectiveCloudShadowMul() {
        double base = cloudMode == CloudMode.MACSHADE_HYPER ? 1.25 : 1.0;
        return base * (cloudShadowStrength / 100.0);
    }

    // --- Shadow getters/setters ---
    public static int shadowSoftness() { return shadowSoftness; }
    public static void setShadowSoftness(final int v) {
        if (ScaleConfig.benchLocked()) return;
        shadowSoftness = Math.clamp(v, 0, 300);
        saveInt("macShadowSoftness", shadowSoftness);
    }

    public static int shadowDarkness() { return shadowDarkness; }
    public static void setShadowDarkness(final int v) {
        if (ScaleConfig.benchLocked()) return;
        shadowDarkness = Math.clamp(v, 0, 100);
        saveInt("macShadowDarkness", shadowDarkness);
    }

    public static int contactShadowStrength() { return contactShadowStrength; }
    public static void setContactShadowStrength(final int v) {
        if (ScaleConfig.benchLocked()) return;
        contactShadowStrength = Math.clamp(v, 0, 200);
        saveInt("macContactShadowStrength", contactShadowStrength);
    }

    public static int canopyShadowLift() { return canopyShadowLift; }
    public static void setCanopyShadowLift(final int v) {
        if (ScaleConfig.benchLocked()) return;
        canopyShadowLift = Math.clamp(v, 0, 200);
        saveInt("macCanopyShadowLift", canopyShadowLift);
    }

    public static int groundBounce() { return groundBounce; }
    public static void setGroundBounce(final int v) {
        if (ScaleConfig.benchLocked()) return;
        groundBounce = Math.clamp(v, 0, 250);
        saveInt("macGroundBounce", groundBounce);
    }

    public static int sunIntensity() { return sunIntensity; }
    public static void setSunIntensity(final int v) {
        if (ScaleConfig.benchLocked()) return;
        sunIntensity = Math.clamp(v, 50, 200);
        saveInt("macSunIntensity", sunIntensity);
    }

    // Effective shadow multipliers
    public static float shadowSoftnessMul() { return shadowSoftness / 100.0F; }
    /** Converts darkness 0..100 into a floor adjustment: 100 = deep shadows (0.0 extra floor), 0 = bright shadows (0.85 floor). */
    public static float shadowFloorOverride(final float baseFloor) {
        float extra = (1.0F - shadowDarkness / 100.0F) * 0.85F;
        return Math.clamp(Math.max(baseFloor, extra), 0.0F, 0.95F);
    }
    public static float contactShadowMul() { return contactShadowStrength / 100.0F; }
    public static float canopyLiftMul() { return canopyShadowLift / 100.0F; }
    public static double groundBounceMul() { return groundBounce / 100.0; }
    public static double sunIntensityMul() { return sunIntensity / 100.0; }

    // --- Bloom & shaft getters/setters ---
    public static int shaftStrength() { return shaftStrength; }
    public static void setShaftStrength(final int v) {
        if (ScaleConfig.benchLocked()) return;
        shaftStrength = Math.clamp(v, 0, 300);
        saveInt("macShaftStrength", shaftStrength);
    }

    public static int bloomStrength() { return bloomStrength; }
    public static void setBloomStrength(final int v) {
        if (ScaleConfig.benchLocked()) return;
        bloomStrength = Math.clamp(v, 0, 300);
        saveInt("macBloomStrength", bloomStrength);
    }

    public static int bloomRadius() { return bloomRadius; }
    public static void setBloomRadius(final int v) {
        if (ScaleConfig.benchLocked()) return;
        bloomRadius = Math.clamp(v, 50, 160);
        saveInt("macBloomRadius", bloomRadius);
    }

    public static double shaftStrengthMul() { return shaftStrength / 100.0; }
    public static double bloomStrengthMul() { return bloomStrength / 100.0; }
    public static double bloomRadiusMul() { return bloomRadius / 100.0; }

    public static int bloomEmissive() { return bloomEmissive; }
    public static void setBloomEmissive(final int v) {
        if (ScaleConfig.benchLocked()) return;
        bloomEmissive = Math.clamp(v, 0, 250);
        saveInt("macBloomEmissive", bloomEmissive);
    }

    public static int bloomHdr() { return bloomHdr; }
    public static void setBloomHdr(final int v) {
        if (ScaleConfig.benchLocked()) return;
        bloomHdr = Math.clamp(v, 0, 250);
        saveInt("macBloomHdr", bloomHdr);
    }

    public static double bloomEmissiveMul() { return bloomEmissive / 100.0; }
    public static double bloomHdrMul() { return bloomHdr / 100.0; }

    // --- Water & SSR getters/setters ---
    public static boolean waterSsrFullRes() { return waterSsrFullRes; }
    public static void setWaterSsrFullRes(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        waterSsrFullRes = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macWaterSsrFullRes", Boolean.toString(v)));
    }

    public static int waterSsrDistance() { return waterSsrDistance; }
    public static void setWaterSsrDistance(final int v) {
        if (ScaleConfig.benchLocked()) return;
        waterSsrDistance = Math.clamp(v, 32, 192);
        saveInt("macWaterSsrDistance", waterSsrDistance);
    }

    public static int waterWaveHeight() { return waterWaveHeight; }
    public static void setWaterWaveHeight(final int v) {
        if (ScaleConfig.benchLocked()) return;
        waterWaveHeight = Math.clamp(v, 0, 250);
        saveInt("macWaterWaveHeight", waterWaveHeight);
    }

    public static int waterWaveSpeed() { return waterWaveSpeed; }
    public static void setWaterWaveSpeed(final int v) {
        if (ScaleConfig.benchLocked()) return;
        waterWaveSpeed = Math.clamp(v, 0, 300);
        saveInt("macWaterWaveSpeed", waterWaveSpeed);
    }

    public static int waterClarity() { return waterClarity; }
    public static void setWaterClarity(final int v) {
        if (ScaleConfig.benchLocked()) return;
        waterClarity = Math.clamp(v, 20, 250);
        saveInt("macWaterClarity", waterClarity);
    }

    public static int waterRefraction() { return waterRefraction; }
    public static void setWaterRefraction(final int v) {
        if (ScaleConfig.benchLocked()) return;
        waterRefraction = Math.clamp(v, 0, 250);
        saveInt("macWaterRefraction", waterRefraction);
    }

    public static int waterGlint() { return waterGlint; }
    public static void setWaterGlint(final int v) {
        if (ScaleConfig.benchLocked()) return;
        waterGlint = Math.clamp(v, 0, 250);
        saveInt("macWaterGlint", waterGlint);
    }

    public static double waterWaveHeightMul() { return waterWaveHeight / 100.0; }
    public static double waterWaveSpeedMul() { return waterWaveSpeed / 100.0; }
    public static double waterAbsorptionMul() { return waterClarity / 100.0; }
    public static double waterRefractionMul() { return waterRefraction / 100.0; }
    public static double waterGlintMul() { return waterGlint / 100.0; }

    // --- Smart Vision Culling getters/setters ---
    public static boolean visionCulling() { return visionCulling; }
    public static void setVisionCulling(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        visionCulling = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macVisionCulling", Boolean.toString(v)));
    }

    public static int cloudMaxDistance() { return cloudMaxDistance; }
    public static void setCloudMaxDistance(final int v) {
        if (ScaleConfig.benchLocked()) return;
        cloudMaxDistance = Math.clamp(v, 1500, 9000);
        saveInt("macCloudMaxDistance", cloudMaxDistance);
    }

    /** Effective cloud ray-march cutoff distance in blocks (cuts off-horizon marching on M1). */
    public static double effectiveCloudMaxDistance(final double stockMax) {
        return visionCulling ? Math.min(stockMax, (double) cloudMaxDistance) : stockMax;
    }

    /** Effective cloud shadow-map ray steps (trims waste when Smart Vision Culling is enabled). */
    public static double effectiveCloudShadowSamples(final boolean high) {
        if (visionCulling) {
            return high ? 12.0 : 8.0;
        }
        return high ? 16.0 : 12.0;
    }

    /** Effective water SSR max ray distance in blocks (clamps rays to visible range when culling is ON). */
    public static double effectiveSsrMaxDistance() {
        double d = waterSsrDistance;
        return visionCulling ? Math.min(d, 128.0) : d;
    }

    // --- Original MacShade feature getters/setters ---
    public static boolean enforceM1Distances() { return enforceM1Distances; }
    public static void setEnforceM1Distances(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        enforceM1Distances = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macEnforceDistances", Boolean.toString(v)));
        if (v) {
            MacShadeCompat.applyDistanceProfile(renderDistanceChunks, simulationDistanceChunks);
        }
    }

    public static int renderDistanceChunks() { return renderDistanceChunks; }
    public static void setRenderDistanceChunks(final int v) {
        if (ScaleConfig.benchLocked()) return;
        renderDistanceChunks = Math.clamp(v, 2, 32);
        saveInt("macRenderDistanceChunks", renderDistanceChunks);
        if (enforceM1Distances) {
            MacShadeCompat.applyDistanceProfile(renderDistanceChunks, simulationDistanceChunks);
        }
    }

    public static int simulationDistanceChunks() { return simulationDistanceChunks; }
    public static void setSimulationDistanceChunks(final int v) {
        if (ScaleConfig.benchLocked()) return;
        simulationDistanceChunks = Math.clamp(v, 5, renderDistanceChunks);
        saveInt("macSimulationDistanceChunks", simulationDistanceChunks);
        if (enforceM1Distances) {
            MacShadeCompat.applyDistanceProfile(renderDistanceChunks, simulationDistanceChunks);
        }
    }

    public static int lodStartChunks() { return lodStartChunks; }
    public static void setLodStartChunks(final int v) {
        if (ScaleConfig.benchLocked()) return;
        lodStartChunks = Math.clamp(v, 2, renderDistanceChunks);
        saveInt("macLodStartChunks", lodStartChunks);
    }

    public static boolean thermalAutoLod() { return thermalAutoLod; }
    public static void setThermalAutoLod(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        thermalAutoLod = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macThermalAutoLod", Boolean.toString(v)));
    }

    public static int thermalLodStartChunks() { return thermalLodStartChunks; }
    public static void setThermalLodStartChunks(final int v) {
        if (ScaleConfig.benchLocked()) return;
        thermalLodStartChunks = Math.clamp(v, 2, lodStartChunks);
        saveInt("macThermalLodStartChunks", thermalLodStartChunks);
    }

    public static boolean fastFog() { return fastFog; }
    public static void setFastFog(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        fastFog = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macFastFog", Boolean.toString(v)));
    }

    public static boolean wavingFoliage() { return wavingFoliage; }
    public static void setWavingFoliage(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        wavingFoliage = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macWavingFoliage", Boolean.toString(v)));
        Shaders.setWaveStrengthPercent(v ? MacShadeTurbo.shaderPack().waveStrength : 0);
    }

    public static boolean waterFresnel() { return waterFresnel; }
    public static void setWaterFresnel(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        waterFresnel = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macWaterFresnel", Boolean.toString(v)));
    }

    public static int warmth() { return warmth; }
    public static void setWarmth(final int v) {
        if (ScaleConfig.benchLocked()) return;
        warmth = Math.clamp(v, 0, 40);
        saveInt("macWarmth", warmth);
    }

    public static int exposure() { return exposure; }
    public static void setExposure(final int v) {
        if (ScaleConfig.benchLocked()) return;
        exposure = Math.clamp(v, 60, 160);
        saveInt("macExposure", exposure);
    }

    public static boolean enableFrameGen() { return enableFrameGen; }
    public static void setEnableFrameGen(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        enableFrameGen = v;
        ScaleConfig.writeProperties(p -> p.setProperty("macEnableFrameGen", Boolean.toString(v)));
    }

    public static int frameGenBlend() { return frameGenBlend; }
    public static void setFrameGenBlend(final int v) {
        if (ScaleConfig.benchLocked()) return;
        frameGenBlend = Math.clamp(v, 0, 100);
        saveInt("macFrameGenBlend", frameGenBlend);
    }


    private static String readString(final String key) {
        Properties p = ScaleConfig.readProperties();
        return p == null ? null : p.getProperty(key);
    }

    private static <E extends Enum<E>> E parseEnum(final String value, final E fallback) {
        if (value == null) {
            return fallback;
        }
        try {
            return Enum.valueOf(fallback.getDeclaringClass(), value.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ignored) {
            return fallback;
        }
    }

    // --- Complementary Unbound getters/setters ---
    public static int compTonemapContrast() { return compTonemapContrast; }
    public static void setCompTonemapContrast(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compTonemapContrast = Math.clamp(v, 80, 140);
        saveInt("compTonemapContrast", compTonemapContrast);
    }

    public static int compSaturation() { return compSaturation; }
    public static void setCompSaturation(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compSaturation = Math.clamp(v, 0, 200);
        saveInt("compSaturation", compSaturation);
    }

    public static int compCaveLift() { return compCaveLift; }
    public static void setCompCaveLift(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compCaveLift = Math.clamp(v, 0, 200);
        saveInt("compCaveLift", compCaveLift);
    }

    public static AuroraStyle compAuroraStyle() { return compAuroraStyle; }
    public static void setCompAuroraStyle(final AuroraStyle v) {
        if (ScaleConfig.benchLocked() || v == null) return;
        compAuroraStyle = v;
        ScaleConfig.writeProperties(p -> p.setProperty("compAuroraStyle", v.name()));
    }

    public static boolean compNightNebula() { return compNightNebula; }
    public static void setCompNightNebula(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        compNightNebula = v;
        ScaleConfig.writeProperties(p -> p.setProperty("compNightNebula", Boolean.toString(v)));
    }

    public static int compNebulaIntensity() { return compNebulaIntensity; }
    public static void setCompNebulaIntensity(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compNebulaIntensity = Math.clamp(v, 0, 200);
        saveInt("compNebulaIntensity", compNebulaIntensity);
    }

    public static int compStarAmount() { return compStarAmount; }
    public static void setCompStarAmount(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compStarAmount = Math.clamp(v, 0, 4);
        saveInt("compStarAmount", compStarAmount);
    }

    public static RainbowMode compRainbowMode() { return compRainbowMode; }
    public static void setCompRainbowMode(final RainbowMode v) {
        if (ScaleConfig.benchLocked() || v == null) return;
        compRainbowMode = v;
        ScaleConfig.writeProperties(p -> p.setProperty("compRainbowMode", v.name()));
    }

    public static int compBloomFog() { return compBloomFog; }
    public static void setCompBloomFog(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compBloomFog = Math.clamp(v, 0, 200);
        saveInt("compBloomFog", compBloomFog);
    }

    public static int compLensFlare() { return compLensFlare; }
    public static void setCompLensFlare(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compLensFlare = Math.clamp(v, 0, 200);
        saveInt("compLensFlare", compLensFlare);
    }

    public static boolean compRainPuddles() { return compRainPuddles; }
    public static void setCompRainPuddles(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        compRainPuddles = v;
        ScaleConfig.writeProperties(p -> p.setProperty("compRainPuddles", Boolean.toString(v)));
    }

    public static int compHandSway() { return compHandSway; }
    public static void setCompHandSway(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compHandSway = Math.clamp(v, 0, 3);
        saveInt("compHandSway", compHandSway);
    }

    public static boolean compWorldOutline() { return compWorldOutline; }
    public static void setCompWorldOutline(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        compWorldOutline = v;
        ScaleConfig.writeProperties(p -> p.setProperty("compWorldOutline", Boolean.toString(v)));
    }

    public static boolean compDarkOutline() { return compDarkOutline; }
    public static void setCompDarkOutline(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        compDarkOutline = v;
        ScaleConfig.writeProperties(p -> p.setProperty("compDarkOutline", Boolean.toString(v)));
    }

    public static int compChromaticAberration() { return compChromaticAberration; }
    public static void setCompChromaticAberration(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compChromaticAberration = Math.clamp(v, 0, 100);
        saveInt("compChromaticAberration", compChromaticAberration);
    }

    public static int compVignette() { return compVignette; }
    public static void setCompVignette(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compVignette = Math.clamp(v, 0, 100);
        saveInt("compVignette", compVignette);
    }

    public static int compMotionBlur() { return compMotionBlur; }
    public static void setCompMotionBlur(final int v) {
        if (ScaleConfig.benchLocked()) return;
        compMotionBlur = Math.clamp(v, 0, 100);
        saveInt("compMotionBlur", compMotionBlur);
    }

    public static boolean compSnowyWorld() { return compSnowyWorld; }
    public static void setCompSnowyWorld(final boolean v) {
        if (ScaleConfig.benchLocked()) return;
        compSnowyWorld = v;
        ScaleConfig.writeProperties(p -> p.setProperty("compSnowyWorld", Boolean.toString(v)));
    }
}
