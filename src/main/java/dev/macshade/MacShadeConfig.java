package dev.macshade;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public final class MacShadeConfig {
    private static final Gson GSON = new GsonBuilder().setPrettyPrinting().create();

    public String activePack = "default_m1";
    public boolean enableShaders = true;

    // 30% internal render resolution upscaled via MetalFX Spatial (HUD stays 100% sharp)
    public float renderScale = 0.30f;
    public boolean enableMetalFXUpscale = true;

    // 3-mode FP16 temporal frame generation (unified-memory compute pass)
    // 0 = ultra-fast 2-tap, 1 = balanced edge-aware, 2 = quality neighborhood-clamped
    public boolean enableFrameGen = true;
    public float frameGenBlend = 0.50f;
    public int frameGenQuality = 1;

    // Disk-backed Metal binary archive cache for faster startups and hot-reloads
    public boolean useBinaryShaderCache = true;

    // LOD + Distance profile (loaded 17, simulated 15, LOD starts after 5 chunks)
    public int lodStartChunks = 5;
    public int renderDistanceChunks = 17;
    public int simulationDistanceChunks = 15;
    public boolean enforceDistances = true;

    // Thermal protection for fanless MacBook Air M1 (pulls LOD closer & trims scale before throttling)
    public boolean thermalAutoLod = true;
    public int thermalLodStartChunks = 3;
    public boolean thermalDynamicScale = true;
    public float dynamicScaleMin = 0.25f;

    // Shader feature flags
    public boolean fastFog = true;
    public boolean wavingFoliage = true;
    public boolean waterFresnel = true;
    public float warmth = 0.14f;
    public float exposure = 1.05f;

    public void clamp() {
        renderScale = Math.max(0.25f, Math.min(1.0f, renderScale));
        dynamicScaleMin = Math.max(0.25f, Math.min(renderScale, dynamicScaleMin));
        frameGenBlend = Math.max(0.0f, Math.min(1.0f, frameGenBlend));
        frameGenQuality = Math.max(0, Math.min(2, frameGenQuality));
        renderDistanceChunks = Math.max(2, Math.min(32, renderDistanceChunks));
        simulationDistanceChunks = Math.max(5, Math.min(renderDistanceChunks, simulationDistanceChunks));
        lodStartChunks = Math.max(2, Math.min(renderDistanceChunks, lodStartChunks));
        thermalLodStartChunks = Math.max(2, Math.min(lodStartChunks, thermalLodStartChunks));
    }

    public static MacShadeConfig load(Path configPath) {
        try {
            if (Files.exists(configPath)) {
                MacShadeConfig cfg = GSON.fromJson(Files.readString(configPath), MacShadeConfig.class);
                if (cfg != null) {
                    cfg.clamp();
                    return cfg;
                }
            }
            MacShadeConfig cfg = new MacShadeConfig();
            cfg.clamp();
            cfg.save(configPath);
            return cfg;
        } catch (IOException e) {
            MacShadeClient.LOGGER.warn("Failed to load MacShade config, using defaults: {}", e.getMessage());
            return new MacShadeConfig();
        }
    }

    public void save(Path configPath) {
        clamp();
        try {
            Files.createDirectories(configPath.getParent());
            Files.writeString(configPath, GSON.toJson(this));
        } catch (IOException e) {
            MacShadeClient.LOGGER.warn("Failed to save MacShade config: {}", e.getMessage());
        }
    }
}
