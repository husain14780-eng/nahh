package dev.macshade;

import java.io.IOException;
import java.io.InputStream;
import java.lang.foreign.*;
import java.lang.invoke.MethodHandle;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;

/**
 * Zero-allocation-per-frame Java 25 FFM bridge to libmacshade_metal.dylib.
 * Launch JVM with: --enable-native-access=ALL-UNNAMED
 */
public final class MetalBridge implements AutoCloseable {
    private static final String LIB_RESOURCE = "/natives/macos-arm64/libmacshade_metal.dylib";

    private boolean available = false;
    private Arena arena;
    private MethodHandle fnInit;
    private MethodHandle fnCompilePipelines;
    private MethodHandle fnCompileFrameGen;
    private MethodHandle fnConfigureScaler;
    private MethodHandle fnUpdateUniforms;
    private MethodHandle fnGetThermalState;
    private MethodHandle fnSetFrameGenMode;
    private MethodHandle fnSetBinaryCacheEnabled;
    private MethodHandle fnSwapFrameGenHistory;
    private MethodHandle fnShutdown;

    public static boolean isAppleSiliconMac() {
        String os = System.getProperty("os.name", "").toLowerCase();
        String arch = System.getProperty("os.arch", "").toLowerCase();
        return os.contains("mac") && (arch.contains("aarch64") || arch.contains("arm64"));
    }

    public boolean init(Path cacheDir) {
        return init(cacheDir, true);
    }

    public boolean init(Path cacheDir, boolean useBinaryCache) {
        if (!isAppleSiliconMac()) {
            MacShadeClient.LOGGER.info("MacShade inactive: requires macOS on Apple Silicon (arm64).");
            return false;
        }

        try {
            Path dylib = extractNativeLib(cacheDir);
            if (dylib == null) {
                MacShadeClient.LOGGER.warn(
                        "libmacshade_metal.dylib not found. Run `bash native/build_dylib.sh` on your Mac first.");
                return false;
            }

            this.arena = Arena.ofShared();
            SymbolLookup lookup = SymbolLookup.libraryLookup(dylib, arena);
            Linker linker = Linker.nativeLinker();

            this.fnInit = linker.downcallHandle(
                    lookup.find("macshade_init").orElseThrow(),
                    FunctionDescriptor.of(ValueLayout.JAVA_INT, ValueLayout.ADDRESS)
            );

            this.fnCompilePipelines = linker.downcallHandle(
                    lookup.find("macshade_compile_pipelines").orElseThrow(),
                    FunctionDescriptor.of(
                            ValueLayout.JAVA_INT,
                            ValueLayout.ADDRESS,
                            ValueLayout.ADDRESS,
                            ValueLayout.ADDRESS,
                            ValueLayout.ADDRESS,
                            ValueLayout.ADDRESS
                    )
            );

            this.fnCompileFrameGen = linker.downcallHandle(
                    lookup.find("macshade_compile_framegen").orElseThrow(),
                    FunctionDescriptor.of(ValueLayout.JAVA_INT, ValueLayout.ADDRESS)
            );

            this.fnConfigureScaler = linker.downcallHandle(
                    lookup.find("macshade_configure_scaler").orElseThrow(),
                    FunctionDescriptor.of(
                            ValueLayout.JAVA_INT,
                            ValueLayout.JAVA_INT,
                            ValueLayout.JAVA_INT,
                            ValueLayout.JAVA_FLOAT,
                            ValueLayout.JAVA_INT
                    )
            );

            // Pre-computed sun/sky/fog uniforms pushed into triple-buffered unified memory (ZERO GPU trig!)
            this.fnUpdateUniforms = linker.downcallHandle(
                    lookup.find("macshade_update_frame_uniforms").orElseThrow(),
                    FunctionDescriptor.ofVoid(
                            ValueLayout.JAVA_FLOAT, // timeSec
                            ValueLayout.JAVA_FLOAT, // sunDirX
                            ValueLayout.JAVA_FLOAT, // sunDirY
                            ValueLayout.JAVA_FLOAT, // sunDirZ
                            ValueLayout.JAVA_FLOAT, // skyR
                            ValueLayout.JAVA_FLOAT, // skyG
                            ValueLayout.JAVA_FLOAT, // skyB
                            ValueLayout.JAVA_FLOAT, // sunR
                            ValueLayout.JAVA_FLOAT, // sunG
                            ValueLayout.JAVA_FLOAT, // sunB
                            ValueLayout.JAVA_FLOAT, // exposure
                            ValueLayout.JAVA_FLOAT, // lodStartDist
                            ValueLayout.JAVA_FLOAT, // fogInvRange
                            ValueLayout.JAVA_FLOAT, // fogBias
                            ValueLayout.JAVA_FLOAT, // fogStrength
                            ValueLayout.JAVA_FLOAT, // frameGenBlend
                            ValueLayout.JAVA_INT    // flags
                    )
            );

            this.fnGetThermalState = linker.downcallHandle(
                    lookup.find("macshade_get_thermal_state").orElseThrow(),
                    FunctionDescriptor.of(ValueLayout.JAVA_INT)
            );

            // Optional v1.1+ exports (bound safely if present)
            this.fnSetFrameGenMode = lookup.find("macshade_set_framegen_mode")
                    .map(sym -> linker.downcallHandle(sym, FunctionDescriptor.ofVoid(ValueLayout.JAVA_INT)))
                    .orElse(null);

            this.fnSetBinaryCacheEnabled = lookup.find("macshade_set_binary_cache_enabled")
                    .map(sym -> linker.downcallHandle(sym, FunctionDescriptor.ofVoid(ValueLayout.JAVA_INT)))
                    .orElse(null);

            this.fnSwapFrameGenHistory = lookup.find("macshade_swap_framegen_history")
                    .map(sym -> linker.downcallHandle(sym, FunctionDescriptor.ofVoid()))
                    .orElse(null);

            this.fnShutdown = linker.downcallHandle(
                    lookup.find("macshade_shutdown").orElseThrow(),
                    FunctionDescriptor.ofVoid()
            );

            if (fnSetBinaryCacheEnabled != null) {
                fnSetBinaryCacheEnabled.invokeExact(useBinaryCache ? 1 : 0);
            }

            try (Arena callArena = Arena.ofConfined()) {
                MemorySegment cCache = callArena.allocateFrom(cacheDir.toAbsolutePath().toString());
                int rc = (int) fnInit.invokeExact(cCache);
                this.available = (rc == 0);
                if (this.available) {
                    MacShadeClient.LOGGER.info("MacShade Metal 3.2 + MetalFX + triple-buffered UMA bridge initialized.");
                } else {
                    MacShadeClient.LOGGER.error("macshade_init returned error code {}", rc);
                }
            }
            return this.available;
        } catch (Throwable t) {
            MacShadeClient.LOGGER.error("Failed to initialize Metal bridge: {}", t.getMessage());
            return false;
        }
    }

    public boolean isAvailable() { return available; }

    public boolean compilePipelines(String packId, String mslSource, String vertFn, String opaqueFragFn, String cutoutFragFn) {
        if (!available) return false;
        try (Arena callArena = Arena.ofConfined()) {
            MemorySegment cId = callArena.allocateFrom(packId);
            MemorySegment cSrc = callArena.allocateFrom(mslSource);
            MemorySegment cVert = callArena.allocateFrom(vertFn);
            MemorySegment cOpaque = callArena.allocateFrom(opaqueFragFn);
            MemorySegment cCutout = callArena.allocateFrom(cutoutFragFn);
            int rc = (int) fnCompilePipelines.invokeExact(cId, cSrc, cVert, cOpaque, cCutout);
            return rc == 0;
        } catch (Throwable t) {
            MacShadeClient.LOGGER.error("Metal shader compilation threw: {}", t.getMessage());
            return false;
        }
    }

    public boolean compileFrameGenKernel(String mslSource) {
        if (!available) return false;
        try (Arena callArena = Arena.ofConfined()) {
            MemorySegment cSrc = callArena.allocateFrom(mslSource);
            int rc = (int) fnCompileFrameGen.invokeExact(cSrc);
            return rc == 0;
        } catch (Throwable t) {
            MacShadeClient.LOGGER.warn("Frame-gen kernel compile failed: {}", t.getMessage());
            return false;
        }
    }

    public void setFrameGenMode(int mode) {
        if (!available || fnSetFrameGenMode == null) return;
        try {
            fnSetFrameGenMode.invokeExact(Math.max(0, Math.min(2, mode)));
        } catch (Throwable t) {
            MacShadeClient.LOGGER.debug("setFrameGenMode error: {}", t.getMessage());
        }
    }

    public void swapFrameGenHistory() {
        if (!available || fnSwapFrameGenHistory == null) return;
        try {
            fnSwapFrameGenHistory.invokeExact();
        } catch (Throwable t) {
            MacShadeClient.LOGGER.debug("swapFrameGenHistory error: {}", t.getMessage());
        }
    }

    public boolean configureScaler(int outWidth, int outHeight, float renderScale, boolean enableMetalFX) {
        if (!available || outWidth <= 0 || outHeight <= 0) return false;
        try {
            int rc = (int) fnConfigureScaler.invokeExact(outWidth, outHeight, renderScale, enableMetalFX ? 1 : 0);
            return rc == 0;
        } catch (Throwable t) {
            MacShadeClient.LOGGER.warn("MetalFX scaler configure error: {}", t.getMessage());
            return false;
        }
    }

    public int getThermalState() {
        if (!available) return 0;
        try {
            return (int) fnGetThermalState.invokeExact();
        } catch (Throwable t) {
            return 0;
        }
    }

    public void updateFrameUniforms(
            float timeSec,
            float sunDirX, float sunDirY, float sunDirZ,
            float skyR, float skyG, float skyB,
            float sunR, float sunG, float sunB,
            float exposure,
            float lodStartDist,
            float fogInvRange, float fogBias, float fogStrength,
            float frameGenBlend,
            int flags
    ) {
        if (!available) return;
        try {
            fnUpdateUniforms.invokeExact(
                    timeSec,
                    sunDirX, sunDirY, sunDirZ,
                    skyR, skyG, skyB,
                    sunR, sunG, sunB,
                    exposure,
                    lodStartDist,
                    fogInvRange, fogBias, fogStrength,
                    frameGenBlend,
                    flags
            );
        } catch (Throwable t) {
            MacShadeClient.LOGGER.debug("Uniform update error: {}", t.getMessage());
        }
    }

    private Path extractNativeLib(Path cacheDir) throws IOException {
        Path devPath = Path.of("native/build/libmacshade_metal.dylib");
        if (Files.exists(devPath)) {
            return devPath.toAbsolutePath();
        }
        try (InputStream in = MetalBridge.class.getResourceAsStream(LIB_RESOURCE)) {
            if (in == null) return null;
            Files.createDirectories(cacheDir);
            Path out = cacheDir.resolve("libmacshade_metal.dylib");
            Files.copy(in, out, StandardCopyOption.REPLACE_EXISTING);
            return out;
        }
    }

    @Override
    public void close() {
        if (available && fnShutdown != null) {
            try {
                fnShutdown.invokeExact();
            } catch (Throwable ignored) {}
        }
        available = false;
        if (arena != null) {
            arena.close();
            arena = null;
        }
    }
}
