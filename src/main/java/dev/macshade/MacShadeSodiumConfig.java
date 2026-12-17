package dev.macshade;

import net.caffeinemc.mods.sodium.api.config.ConfigEntryPoint;
import net.caffeinemc.mods.sodium.api.config.StorageEventHandler;
import net.caffeinemc.mods.sodium.api.config.structure.ConfigBuilder;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;

/**
 * Adds a dedicated "MacShade" page inside Sodium's Video Settings screen
 * (Options -> Video Settings -> MacShade) using Sodium's official Config API.
 * Loaded only when Sodium is present via the "sodium:config_api_user" entrypoint.
 */
public final class MacShadeSodiumConfig implements ConfigEntryPoint {

    private static Identifier id(String path) {
        return Identifier.parse("macshade:" + path);
    }

    private static String formatFrameGenMode(int mode) {
        return switch (mode) {
            case 0 -> "Ultra-Fast (2-tap)";
            case 1 -> "Balanced (Edge)";
            case 2 -> "Quality (Clamped)";
            default -> "Balanced (Edge)";
        };
    }

    @Override
    public void registerConfigLate(ConfigBuilder builder) {
        final StorageEventHandler saveAndApply = MacShadeClient::applyConfigFromUI;

        builder.registerOwnModOptions()
                .setName("MacShade")
                .addPage(builder.createOptionPage()
                        .setName(Component.literal("MacShade"))
                        .addOptionGroup(builder.createOptionGroup()
                                .setName(Component.literal("Upscaling & Frame Generation"))
                                .addOption(builder.createBooleanOption(id("enable_shaders"))
                                        .setName(Component.literal("Enable MacShade"))
                                        .setTooltip(Component.literal("Toggle the custom Apple Metal 3.2 shader pipeline."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().enableShaders = v,
                                                () -> MacShadeClient.config().enableShaders)
                                        .setDefaultValue(true))
                                .addOption(builder.createBooleanOption(id("metalfx_upscale"))
                                        .setName(Component.literal("MetalFX Spatial Upscaling"))
                                        .setTooltip(Component.literal("Upscale internal render resolution using Apple MetalFX while keeping the HUD 100% sharp."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().enableMetalFXUpscale = v,
                                                () -> MacShadeClient.config().enableMetalFXUpscale)
                                        .setDefaultValue(true))
                                .addOption(builder.createIntegerOption(id("render_scale"))
                                        .setName(Component.literal("Internal Render Scale"))
                                        .setTooltip(Component.literal("World rendering resolution before MetalFX upscaling. Lower values boost FPS on M1."))
                                        .setRange(25, 100, 5)
                                        .setValueFormatter(v -> Component.literal(v + "%"))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().renderScale = v / 100.0f,
                                                () -> Math.round(MacShadeClient.config().renderScale * 100.0f))
                                        .setDefaultValue(30))
                                .addOption(builder.createBooleanOption(id("framegen_enabled"))
                                        .setName(Component.literal("Frame Generation"))
                                        .setTooltip(Component.literal("Enable FP16 temporal frame interpolation compute pass on Apple Silicon unified memory."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().enableFrameGen = v,
                                                () -> MacShadeClient.config().enableFrameGen)
                                        .setDefaultValue(true))
                                .addOption(builder.createIntegerOption(id("framegen_quality"))
                                        .setName(Component.literal("Frame Gen Quality"))
                                        .setTooltip(Component.literal("0: Ultra-Fast 2-tap | 1: Balanced Edge-Aware | 2: Quality Neighborhood-Clamped (least ghosting)."))
                                        .setRange(0, 2, 1)
                                        .setValueFormatter(v -> Component.literal(formatFrameGenMode(v)))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().frameGenQuality = v,
                                                () -> MacShadeClient.config().frameGenQuality)
                                        .setDefaultValue(1))
                                .addOption(builder.createIntegerOption(id("framegen_blend"))
                                        .setName(Component.literal("Frame Gen Blend"))
                                        .setTooltip(Component.literal("Interpolation mix between previous and current frame (50% = balanced smoothness)."))
                                        .setRange(0, 100, 5)
                                        .setValueFormatter(v -> Component.literal(v + "%"))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().frameGenBlend = v / 100.0f,
                                                () -> Math.round(MacShadeClient.config().frameGenBlend * 100.0f))
                                        .setDefaultValue(50))
                                .addOption(builder.createBooleanOption(id("binary_cache"))
                                        .setName(Component.literal("Binary Shader Cache"))
                                        .setTooltip(Component.literal("Persist compiled Metal pipelines to ~/Library/Caches/MacShade for faster startups and reloads."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().useBinaryShaderCache = v,
                                                () -> MacShadeClient.config().useBinaryShaderCache)
                                        .setDefaultValue(true)))
                        .addOptionGroup(builder.createOptionGroup()
                                .setName(Component.literal("LOD & M1 Thermal Protection"))
                                .addOption(builder.createIntegerOption(id("lod_start_chunks"))
                                        .setName(Component.literal("LOD Start Distance"))
                                        .setTooltip(Component.literal("Chunk distance where shaders switch to fast low-ALU LOD shading."))
                                        .setRange(2, 32, 1)
                                        .setValueFormatter(v -> Component.literal(v + " chunks"))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().lodStartChunks = v,
                                                () -> MacShadeClient.config().lodStartChunks)
                                        .setDefaultValue(5))
                                .addOption(builder.createBooleanOption(id("thermal_auto_lod"))
                                        .setName(Component.literal("Thermal Auto-LOD"))
                                        .setTooltip(Component.literal("Pulls LOD closer when macOS reports Serious or Critical thermal state on a fanless M1 Air."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().thermalAutoLod = v,
                                                () -> MacShadeClient.config().thermalAutoLod)
                                        .setDefaultValue(true))
                                .addOption(builder.createIntegerOption(id("thermal_lod_chunks"))
                                        .setName(Component.literal("Thermal LOD Distance"))
                                        .setTooltip(Component.literal("LOD threshold used while thermally throttling."))
                                        .setRange(2, 16, 1)
                                        .setValueFormatter(v -> Component.literal(v + " chunks"))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().thermalLodStartChunks = v,
                                                () -> MacShadeClient.config().thermalLodStartChunks)
                                        .setDefaultValue(3))
                                .addOption(builder.createBooleanOption(id("thermal_dynamic_scale"))
                                        .setName(Component.literal("Thermal Dynamic Scale"))
                                        .setTooltip(Component.literal("Temporarily lowers render scale by 5% during Critical thermal pressure."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().thermalDynamicScale = v,
                                                () -> MacShadeClient.config().thermalDynamicScale)
                                        .setDefaultValue(true))
                                .addOption(builder.createIntegerOption(id("dynamic_scale_min"))
                                        .setName(Component.literal("Min Dynamic Scale"))
                                        .setTooltip(Component.literal("Lowest render scale thermal protection is allowed to drop to."))
                                        .setRange(25, 100, 5)
                                        .setValueFormatter(v -> Component.literal(v + "%"))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().dynamicScaleMin = v / 100.0f,
                                                () -> Math.round(MacShadeClient.config().dynamicScaleMin * 100.0f))
                                        .setDefaultValue(25)))
                        .addOptionGroup(builder.createOptionGroup()
                                .setName(Component.literal("Shader Effects & Tone"))
                                .addOption(builder.createBooleanOption(id("fast_fog"))
                                        .setName(Component.literal("Fast Linear Fog"))
                                        .setTooltip(Component.literal("Single-MAD linear distance fog tuned for M1."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().fastFog = v,
                                                () -> MacShadeClient.config().fastFog)
                                        .setDefaultValue(true))
                                .addOption(builder.createBooleanOption(id("waving_foliage"))
                                        .setName(Component.literal("Waving Foliage"))
                                        .setTooltip(Component.literal("Vertex animation for leaves and grass inside the LOD distance."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().wavingFoliage = v,
                                                () -> MacShadeClient.config().wavingFoliage)
                                        .setDefaultValue(true))
                                .addOption(builder.createBooleanOption(id("water_fresnel"))
                                        .setName(Component.literal("Water Fresnel & Shimmer"))
                                        .setTooltip(Component.literal("Animated sky reflection shimmer on nearby water."))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().waterFresnel = v,
                                                () -> MacShadeClient.config().waterFresnel)
                                        .setDefaultValue(true))
                                .addOption(builder.createIntegerOption(id("warmth"))
                                        .setName(Component.literal("Sunlight Warmth"))
                                        .setTooltip(Component.literal("Color warmth applied to precomputed sunlight tint."))
                                        .setRange(0, 100, 2)
                                        .setValueFormatter(v -> Component.literal(v + "%"))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().warmth = v / 100.0f,
                                                () -> Math.round(MacShadeClient.config().warmth * 100.0f))
                                        .setDefaultValue(14))
                                .addOption(builder.createIntegerOption(id("exposure"))
                                        .setName(Component.literal("Exposure"))
                                        .setTooltip(Component.literal("ACES tone-map exposure multiplier."))
                                        .setRange(50, 200, 5)
                                        .setValueFormatter(v -> Component.literal(v + "%"))
                                        .setStorageHandler(saveAndApply)
                                        .setBinding(v -> MacShadeClient.config().exposure = v / 100.0f,
                                                () -> Math.round(MacShadeClient.config().exposure * 100.0f))
                                        .setDefaultValue(105)))
                );
    }
}
