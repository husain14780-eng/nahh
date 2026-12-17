package dev.macshade;

import net.fabricmc.loader.api.FabricLoader;

/**
 * Lightweight, reflection-free compatibility layer for Sodium (0.9.4+) and Sodium Extra (0.9.9+).
 * Keeps Sodium's terrain meshing and Sodium Extra's controls intact while MacShade applies
 * 30% render scale + MetalFX, frame generation, and 5-chunk LOD thresholds.
 */
public final class SodiumCompat {
    private static boolean sodiumLoaded = false;
    private static boolean sodiumExtraLoaded = false;

    private SodiumCompat() {}

    public static void detect() {
        FabricLoader loader = FabricLoader.getInstance();
        sodiumLoaded = loader.isModLoaded("sodium");
        sodiumExtraLoaded = loader.isModLoaded("sodium-extra");

        if (sodiumLoaded) {
            String ver = loader.getModContainer("sodium")
                    .map(c -> c.getMetadata().getVersion().getFriendlyString())
                    .orElse("unknown");
            MacShadeClient.LOGGER.info("MacShade detected Sodium {} — keeping Sodium terrain meshing active.", ver);
        }
        if (sodiumExtraLoaded) {
            String ver = loader.getModContainer("sodium-extra")
                    .map(c -> c.getMetadata().getVersion().getFriendlyString())
                    .orElse("unknown");
            MacShadeClient.LOGGER.info("MacShade detected Sodium Extra {} — respecting fog/extra settings.", ver);
        }
    }

    public static boolean isSodiumLoaded() { return sodiumLoaded; }
    public static boolean isSodiumExtraLoaded() { return sodiumExtraLoaded; }
    public static boolean shouldApplyFastFog(MacShadeConfig config) { return config.fastFog; }
}
