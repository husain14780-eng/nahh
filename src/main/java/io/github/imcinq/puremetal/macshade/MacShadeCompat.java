package io.github.imcinq.puremetal.macshade;

import io.github.imcinq.puremetal.lod.TerrainLodConfig;
import io.github.imcinq.puremetal.visual.Shaders;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.client.Minecraft;
import net.minecraft.client.Options;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Full compatibility & M1 runtime layer ported from standalone MacShade (dev.macshade):
 *  - Detects Sodium (0.9.4+) and Sodium Extra (0.9.9+) safely without reflection
 *  - Enforces MacShade's M1 distance profile (17 render / 15 simulation chunks, 5-chunk LOD)
 *  - Polls macOS NSProcessInfo thermalState once every 32 ticks for Thermal Auto-LOD
 *    (pulls LOD tighter and pauses waving foliage before a fanless M1 Air throttles)
 */
public final class MacShadeCompat {
    private static final Logger LOGGER = LoggerFactory.getLogger("MacShade");

    private static volatile boolean detected = false;
    private static volatile boolean sodiumLoaded = false;
    private static volatile boolean sodiumExtraLoaded = false;
    private static volatile int tickCounter = 0;
    private static volatile int cachedThermalState = 0;
    private static volatile boolean thermalThrottled = false;

    private MacShadeCompat() {
    }

    public static void detect() {
        if (detected) return;
        detected = true;
        FabricLoader loader = FabricLoader.getInstance();
        sodiumLoaded = loader.isModLoaded("sodium");
        sodiumExtraLoaded = loader.isModLoaded("sodium-extra");
        if (sodiumLoaded) {
            String ver = loader.getModContainer("sodium")
                .map(c -> c.getMetadata().getVersion().getFriendlyString())
                .orElse("unknown");
            LOGGER.info("MacShade detected Sodium {} — keeping Sodium terrain meshing active.", ver);
        }
        if (sodiumExtraLoaded) {
            String ver = loader.getModContainer("sodium-extra")
                .map(c -> c.getMetadata().getVersion().getFriendlyString())
                .orElse("unknown");
            LOGGER.info("MacShade detected Sodium Extra {} — respecting extra/fog settings.", ver);
        }
    }

    public static boolean isSodiumLoaded() {
        detect();
        return sodiumLoaded;
    }

    public static boolean isSodiumExtraLoaded() {
        detect();
        return sodiumExtraLoaded;
    }

    public static int cachedThermalState() {
        return cachedThermalState;
    }

    public static boolean isThermalThrottled() {
        return thermalThrottled;
    }

    /** Applies MacShade's M1 distance profile (render/simulation chunks) safely. */
    public static void applyDistanceProfile(final int renderChunks, final int simulationChunks) {
        try {
            Minecraft mc = Minecraft.getInstance();
            if (mc == null || mc.options == null) return;
            Options o = mc.options;
            int r = Math.clamp(renderChunks, 2, 32);
            int s = Math.clamp(simulationChunks, 5, r);
            o.renderDistance().set(r);
            o.simulationDistance().set(s);
            o.save();
            LOGGER.info("MacShade applied M1 distance profile: render={} chunks, simulation={} chunks.", r, s);
        } catch (Throwable ignored) {
            // Safe no-op if called before Minecraft options initialize
        }
    }

    /**
     * Call once per client tick: polls macOS thermalState every 32 ticks (zero per-frame overhead).
     * When thermalAutoLod is enabled and macOS reports Serious/Critical (state >= 2), pulls
     * Terrain LOD tighter and temporarily lowers wave strength to avoid GPU clock throttling.
     */
    public static void pollThermalTick() {
        if (!MacShadeTuning.thermalAutoLod()) {
            thermalThrottled = false;
            return;
        }
        if ((tickCounter++ & 31) != 0) {
            return;
        }
        int state = MacShadeTurbo.thermalState();
        cachedThermalState = state;
        boolean shouldThrottle = state >= 2;
        if (shouldThrottle && !thermalThrottled) {
            thermalThrottled = true;
            TerrainLodConfig.setEnabled(true);
            int ratio = Math.clamp((int) Math.round((MacShadeTuning.thermalLodStartChunks() / 16.0) * 100.0), TerrainLodConfig.MIN_RATIO, 100);
            TerrainLodConfig.setRatioPercent(ratio);
            Shaders.setWaveStrengthPercent(0);
            LOGGER.info("MacShade Thermal Auto-LOD engaged (thermalState={}): LOD ratio={}%, waving foliage paused.", state, ratio);
        } else if (!shouldThrottle && thermalThrottled) {
            thermalThrottled = false;
            int ratio = Math.clamp((int) Math.round((MacShadeTuning.lodStartChunks() / 16.0) * 100.0), TerrainLodConfig.MIN_RATIO, 100);
            TerrainLodConfig.setRatioPercent(ratio);
            Shaders.setWaveStrengthPercent(MacShadeTuning.wavingFoliage() ? MacShadeTurbo.shaderPack().waveStrength : 0);
            LOGGER.info("MacShade Thermal Auto-LOD released (thermalState={}).", state);
        }
    }
}
