package dev.macshade;

import com.mojang.blaze3d.platform.InputConstants;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;
import net.minecraft.client.KeyMapping;
import net.minecraft.client.Minecraft;
import net.minecraft.network.chat.Component;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.nio.file.Path;

public final class MacShadeClient implements ClientModInitializer {
    public static final String MOD_ID = "macshade";
    public static final Logger LOGGER = LoggerFactory.getLogger(MOD_ID);

    private static MacShadeConfig config;
    private static Path configPath;
    private static MetalBridge bridge;
    private static ShaderPackManager packManager;
    private static long startNanos;
    private static int lastWidth = -1;
    private static int lastHeight = -1;
    private static float lastEffectiveScale = -1.0f;
    private static boolean appliedDistances = false;
    private static int tickCounter = 0;
    private static int cachedThermalState = 0;

    public static final int FLAG_FAST_FOG       = 1 << 0;
    public static final int FLAG_WAVING_FOLIAGE = 1 << 1;
    public static final int FLAG_WATER_FRESNEL  = 1 << 2;
    public static final int FLAG_FRAMEGEN       = 1 << 3;
    public static final int FLAG_LOD_ENABLED    = 1 << 4;

    private static float lerp(float a, float b, float t) {
        return a + (b - a) * t;
    }

    /**
     * Persists config changes made from Sodium's Video Settings screen and triggers
     * an immediate scaler/frame-gen update on the next client tick.
     */
    public static void applyConfigFromUI() {
        if (config == null) return;
        if (configPath != null) {
            config.save(configPath);
        }
        lastEffectiveScale = -1.0f;
        if (bridge != null && bridge.isAvailable()) {
            bridge.setFrameGenMode(config.frameGenQuality);
        }
    }

    @Override
    public void onInitializeClient() {
        startNanos = System.nanoTime();
        SodiumCompat.detect();

        Path gameDir = Minecraft.getInstance().gameDirectory.toPath();
        configPath = gameDir.resolve("config/macshade.json");
        Path cacheDir = Path.of(System.getProperty("user.home"), "Library/Caches/MacShade");

        config = MacShadeConfig.load(configPath);
        packManager = new ShaderPackManager(gameDir);
        packManager.ensureDefaultPackInstalled();

        bridge = new MetalBridge();
        if (bridge.init(cacheDir, config.useBinaryShaderCache) && config.enableShaders) {
            bridge.setFrameGenMode(config.frameGenQuality);
            packManager.loadAndCompile(config.activePack, bridge);
        }

        KeyMapping reloadKey = KeyBindingHelper.registerKeyMapping(new KeyMapping(
                "key.macshade.reload", InputConstants.Type.KEYSYM, InputConstants.KEY_R, KeyMapping.Category.MISC
        ));
        KeyMapping toggleKey = KeyBindingHelper.registerKeyMapping(new KeyMapping(
                "key.macshade.toggle", InputConstants.Type.KEYSYM, InputConstants.KEY_K, KeyMapping.Category.MISC
        ));
        KeyMapping frameGenKey = KeyBindingHelper.registerKeyMapping(new KeyMapping(
                "key.macshade.framegen", InputConstants.Type.KEYSYM, InputConstants.KEY_G, KeyMapping.Category.MISC
        ));

        ClientTickEvents.END_CLIENT_TICK.register(client -> {
            if (config.enforceDistances && !appliedDistances && client.options != null) {
                client.options.renderDistance().set(config.renderDistanceChunks);
                client.options.simulationDistance().set(config.simulationDistanceChunks);
                appliedDistances = true;
                LOGGER.info("MacShade set render={} chunks, simulation={} chunks, LOD>{} chunks.",
                        config.renderDistanceChunks, config.simulationDistanceChunks, config.lodStartChunks);
            }

            while (reloadKey.consumeClick()) {
                config = MacShadeConfig.load(configPath);
                lastEffectiveScale = -1.0f;
                bridge.setFrameGenMode(config.frameGenQuality);
                boolean ok = packManager.loadAndCompile(config.activePack, bridge);
                if (client.player != null) {
                    client.player.displayClientMessage(
                            Component.literal(ok ? "[MacShade] Reloaded: " + config.activePack : "[MacShade] Reload failed"),
                            true
                    );
                }
            }

            while (toggleKey.consumeClick()) {
                config.enableShaders = !config.enableShaders;
                config.save(configPath);
                if (client.player != null) {
                    client.player.displayClientMessage(
                            Component.literal("[MacShade] Shaders " + (config.enableShaders ? "ON" : "OFF")),
                            true
                    );
                }
            }

            while (frameGenKey.consumeClick()) {
                config.enableFrameGen = !config.enableFrameGen;
                config.save(configPath);
                if (client.player != null) {
                    client.player.displayClientMessage(
                            Component.literal("[MacShade] Frame Gen " + (config.enableFrameGen ? "ON" : "OFF")),
                            true
                    );
                }
            }

            if (!config.enableShaders || !bridge.isAvailable() || client.getWindow() == null) {
                return;
            }

            // Poll macOS thermal state every 32 ticks (~1.6s), never per frame
            if ((tickCounter++ & 31) == 0 && (config.thermalAutoLod || config.thermalDynamicScale)) {
                cachedThermalState = bridge.getThermalState();
            }

            // Gentle dynamic render-scale step-down when fanless M1 Air hits Critical thermal state
            float effectiveScale = config.renderScale;
            if (config.thermalDynamicScale && cachedThermalState >= 3) {
                effectiveScale = Math.max(config.dynamicScaleMin, config.renderScale - 0.05f);
            }

            int w = client.getWindow().getWidth();
            int h = client.getWindow().getHeight();
            if (w != lastWidth || h != lastHeight || Math.abs(effectiveScale - lastEffectiveScale) > 0.001f) {
                lastWidth = w;
                lastHeight = h;
                lastEffectiveScale = effectiveScale;
                bridge.configureScaler(w, h, effectiveScale, config.enableMetalFXUpscale);
            }

            if (client.level != null) {
                int effectiveLodChunks = (config.thermalAutoLod && cachedThermalState >= 2)
                        ? config.thermalLodStartChunks
                        : config.lodStartChunks;
                float lodStartDist = effectiveLodChunks * 16.0f;

                // Wrap elapsed daily in double precision before converting to float to prevent shader sin() drift
                float elapsed = (float) (((System.nanoTime() - startNanos) * 1e-9) % 86400.0);
                float sunAngle = (client.level.getDayTime() % 24000L) / 24000.0f * (float) (Math.PI * 2.0);
                float rain = client.level.getRainLevel(1.0f);

                float sx = (float) Math.cos(sunAngle);
                float sy = Math.max((float) Math.sin(sunAngle), 0.12f);
                float sz = 0.32f;
                float invLen = 1.0f / (float) Math.sqrt(sx * sx + sy * sy + sz * sz);
                sx *= invLen; sy *= invLen; sz *= invLen;

                float skyR = lerp(0.72f, 0.58f, rain);
                float skyG = lerp(0.82f, 0.64f, rain);
                float skyB = lerp(0.98f, 0.72f, rain);

                float sunR = lerp(1.0f, 0.70f, rain) * 0.68f;
                float sunG = lerp(0.95f - config.warmth * 0.25f, 0.73f, rain) * 0.68f;
                float sunB = lerp(0.85f - config.warmth * 0.35f, 0.78f, rain) * 0.68f;

                float fogStart = lodStartDist * 0.85f;
                float fogEnd = config.renderDistanceChunks * 16.0f;
                float fogInvRange = 1.0f / Math.max(16.0f, fogEnd - fogStart);
                float fogBias = -fogStart * fogInvRange;
                float fogStrength = 0.48f + 0.30f * rain;

                int flags = (SodiumCompat.shouldApplyFastFog(config) ? FLAG_FAST_FOG : 0)
                        | (config.wavingFoliage && cachedThermalState < 2 ? FLAG_WAVING_FOLIAGE : 0)
                        | (config.waterFresnel ? FLAG_WATER_FRESNEL : 0)
                        | (config.enableFrameGen ? FLAG_FRAMEGEN : 0)
                        | FLAG_LOD_ENABLED;

                bridge.updateFrameUniforms(
                        elapsed,
                        sx, sy, sz,
                        skyR, skyG, skyB,
                        sunR, sunG, sunB,
                        config.exposure,
                        lodStartDist,
                        fogInvRange, fogBias, fogStrength,
                        config.frameGenBlend,
                        flags
                );
            }
        });

        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            if (bridge != null) bridge.close();
        }));
    }

    public static MacShadeConfig config() { return config; }
    public static MetalBridge bridge() { return bridge; }
}
