# MacShade — Max-FPS Custom Apple Metal 3.2 Shader Loader (Minecraft 26.4 Fabric)

A lightweight, **non-Iris** custom shader loader built specifically for **MacBook Air M1 (Apple Silicon, macOS Sequoia 15+)**, **Minecraft 26.4**, **Fabric Loader 0.20.1**, **Java 25 (ARM64)**, **Sodium 0.9.4+**, and **Sodium Extra 0.9.9+**.

## Optimizations Built In

- **In-Game Sodium Video Settings Page** — Adds **Options → Video Settings → MacShade** via Sodium's official `ConfigEntryPoint` API (`sodium:config_api_user`) so you can tweak render scale, MetalFX, frame-gen mode/blend, LOD, thermal protection, fog, waving foliage, water shimmer, warmth, and exposure without editing JSON.
- **FP16 (`half`/`half3`/`half4`) + `fma()` Everywhere** — 2x ALU throughput and lower register/bandwidth pressure on Apple M1 (Apple7) GPUs.
- **Split Opaque HSR Pass (`[[early_fragment_tests]]`, no `discard_fragment()`, no blending)** — unlocks Apple Silicon Hidden Surface Removal early-Z skip for solid terrain while keeping alpha-tested leaves/water in the cutout pass.
- **Memoryless Depth + Lossless DCC Color Target** — `MTLStorageModeMemoryless` depth with `MTLStoreActionDontCare` never touches RAM; removing `ShaderWrite` from the internal color target enables Apple Silicon delta color compression (DCC).
- **Zero-Allocation Render Hot Path** — `MTLRenderPassDescriptor`, `MTLCommandBufferDescriptor`, `MTLDepthStencilState`, and `MTLSamplerState` are pre-allocated once at init; zero Objective-C allocations per frame.
- **Metal 3.2 Fast Math + `MTLBinaryArchive` Disk Cache** — uses macOS Sequoia 15 `MTLMathModeFast` + `MTLMathFloatingPointFunctionsFast` and persists compiled pipelines to `~/Library/Caches/MacShade/macshade_pipelines.metallib` for fast startups and hot-reloads.
- **Explicit Vertex Descriptor (Buffer Slot 2)** — matches `terrain.metal` attributes 0–4 without colliding with `FrameUniforms` (slot 0) or `viewProj` (slot 1).
- **Triple-Buffered Write-Combined Uniform Ring + Semaphore Helpers** — CPU precomputes sun vector, sky/sun tint, and linear fog once per tick into UMA shared buffers with zero GPU trig.
- **30% Internal Render Scale + MetalFX Spatial Upscaling** — world renders at 30% resolution; HUD stays 100% sharp.
- **3-Mode FP16 Temporal Frame Generation (`framegen.metal`)** — SIMD-aligned (`16x8` = 4 M1 32-wide SIMD groups) `dispatchThreads` with O(1) zero-copy history pointer swapping:
  - `0` — Ultra-Fast 2-tap luma-adaptive blend (maximum FPS)
  - `1` — Balanced edge-aware smoothstep blend (default, eliminates hard popping)
  - `2` — Quality 5-tap cross-neighborhood clamping (minimizes ghosting on fast turns)
- **5-Chunk LOD + 17/15 Distances + Thermal Auto-LOD & Dynamic Scale** — pulls LOD to 3 chunks on `Serious` thermal state and steps render scale down by 5% (to `dynamicScaleMin`) on `Critical` thermal state on a fanless M1 Air.
- **Native `-O3 -flto -mcpu=apple-m1` Build** + **ARM64 Java 25 ZGC JVM flags** in `macos/jvm_args_m1.txt`.

## Controls

- **`Options → Video Settings → MacShade`** — in-game Sodium settings page (changes save to `config/macshade.json` and apply immediately on **Apply**)
- **`R`** — reload `config/macshade.json`, recompile active `.metal` pack + frame-gen kernel
- **`K`** — toggle MacShade on/off
- **`G`** — toggle Frame Generation on/off

## Key Config Options (`config/macshade.json`)

| Key | Default | Description |
| --- | --- | --- |
| `renderScale` | `0.30` | Internal world render scale (0.25–1.0) upscaled via MetalFX |
| `enableFrameGen` | `true` | Enable FP16 temporal frame interpolation |
| `frameGenQuality` | `1` | `0` = ultra-fast, `1` = balanced edge-aware, `2` = neighborhood-clamped |
| `frameGenBlend` | `0.50` | Temporal blend factor (0.0–1.0) |
| `useBinaryShaderCache` | `true` | Cache compiled pipelines in `~/Library/Caches/MacShade` |
| `lodStartChunks` | `5` | Distance where fast LOD shading begins |
| `renderDistanceChunks` | `17` | Enforced render distance |
| `simulationDistanceChunks` | `15` | Enforced simulation distance |
| `thermalAutoLod` | `true` | Drop LOD to `thermalLodStartChunks` (`3`) on Serious/Critical thermals |
| `thermalDynamicScale` | `true` | Gently trim `renderScale` on Critical thermals |

## Build & Run on MacBook Air M1

1. Build the native Metal 3.2 + MetalFX library:
   ```bash
   cd native && bash build_dylib.sh
   ```
2. Build the Fabric mod JAR (`buildMetalNative` runs automatically on macOS):
   ```bash
   cd .. && gradle build
   ```
3. Launch Minecraft 26.4 (Fabric) with the flags in `macos/jvm_args_m1.txt`.

## GitHub Workflows Included

- **`.github/workflows/build.yml`** — Runs on `macos-15` (ARM64) on every push/PR/manual dispatch. Compiles `libmacshade_metal.dylib`, verifies `arm64` Mach-O architecture, offline-compiles `terrain.metal` and `framegen.metal` with `xcrun -sdk macosx metal` (Metal 3.2), builds the Java 25 Fabric JAR, and uploads both artifacts.
- **`.github/workflows/release.yml`** — Triggers on `v*` tags to build and publish the JAR, standalone `libmacshade_metal.dylib`, `jvm_args_m1.txt`, and `SHA256SUMS.txt` to GitHub Releases.

## Remaining Step on Your Mac

The native Metal 3.2/MetalFX pipeline, binary shader cache, vertex descriptor, frame-gen kernel, Sodium Video Settings page, config, and Sodium compatibility layer are ready to compile. The final integration step (requiring Xcode + Minecraft 26.4's live rendering classes) is wiring the `CAMetalLayer` swapchain and terrain draw-call handoff into `macshade_begin_terrain_pass()`, `macshade_encode_upscale()`, `macshade_encode_framegen()`, and `macshade_swap_framegen_history()`.

## License

MIT — see [LICENSE](LICENSE).
