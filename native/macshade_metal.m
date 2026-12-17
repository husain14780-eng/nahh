#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <MetalFX/MetalFX.h>
#import <QuartzCore/QuartzCore.h>
#include <dispatch/dispatch.h>
#include <stdint.h>
#include <string.h>
#include <math.h>

#define MACSHADE_RING_SIZE 3

// Pre-computed per-frame uniform layout (matches terrain.metal FrameUniforms byte-for-byte, 80 bytes).
typedef struct __attribute__((aligned(16))) {
    float timeSec;
    float sunDirX, sunDirY, sunDirZ;
    float skyR, skyG, skyB, _p0;
    float sunR, sunG, sunB, _p1;
    float exposure;
    float lodStartDist;
    float fogInvRange;
    float fogBias;
    float fogStrength;
    float frameGenBlend;
    uint32_t flags;
    uint32_t _p2;
} MacShadeUniforms;

// Matches FrameGenParams in default_pack/framegen.metal byte-for-byte (8 bytes).
typedef struct {
    float blend;
    uint32_t mode; // 0 = ultra-fast 2-tap, 1 = balanced edge-aware, 2 = quality neighborhood-clamped
} MacShadeFrameGenParams;

static id<MTLDevice> gDevice = nil;
static id<MTLCommandQueue> gQueue = nil;
static id<MTLLibrary> gActiveLibrary = nil;
static id<MTLBinaryArchive> gBinaryArchive = nil;
static NSURL *gArchiveURL = nil;
static BOOL gUseBinaryCache = YES;

// Separate opaque (HSR early-Z, no blending, no discard) and cutout (alpha-test) pipelines
static id<MTLRenderPipelineState> gOpaquePipeline = nil;
static id<MTLRenderPipelineState> gCutoutPipeline = nil;
static id<MTLComputePipelineState> gFrameGenPipeline = nil;
static id<MTLFXSpatialScaler> gSpatialScaler = nil;

// Cached immutable state objects — zero Objective-C allocations on the render hot path
static id<MTLDepthStencilState> gOpaqueDepthState = nil;
static id<MTLDepthStencilState> gCutoutDepthState = nil;
static id<MTLSamplerState> gLinearSampler = nil;
static MTLCommandBufferDescriptor *gFastCmdDesc = nil;
static MTLRenderPassDescriptor *gTerrainRPD = nil;

// Triple-buffered shared uniform ring eliminates CPU/GPU sync bubbles on Apple Silicon UMA
static id<MTLBuffer> gUniformRing[MACSHADE_RING_SIZE];
static uint32_t gRingIndex = 0;
static dispatch_semaphore_t gInFlightSem = nil;

// Untracked private render targets minimize driver hazard-tracking overhead
static id<MTLTexture> gInternalColorTex = nil;
static id<MTLTexture> gInternalDepthTex = nil;
static id<MTLTexture> gPrevFrameTex = nil;
static id<MTLTexture> gUpscaledTex = nil;
static id<MTLTexture> gFrameGenOutTex = nil;

static NSUInteger gOutWidth = 0, gOutHeight = 0;
static NSUInteger gInWidth = 0, gInHeight = 0;
static NSString *gCacheDir = nil;
static MacShadeUniforms gUniforms;
static uint32_t gFrameGenMode = 1; // Default: balanced edge-aware FP16

static id<MTLTexture> makePrivateTex(NSUInteger w, NSUInteger h, MTLPixelFormat fmt, MTLTextureUsage usage) {
    MTLTextureDescriptor *td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:fmt
                                                                                  width:w
                                                                                 height:h
                                                                              mipmapped:NO];
    td.storageMode = MTLStorageModePrivate;
    td.hazardTrackingMode = MTLHazardTrackingModeUntracked;
    td.usage = usage;
    return [gDevice newTextureWithDescriptor:td];
}

// Matches VertexIn in default_pack/terrain.metal.
// Uses vertex buffer index 2 so it never collides with FrameUniforms (0) or viewProj (1).
static MTLVertexDescriptor *makeTerrainVertexDescriptor(void) {
    MTLVertexDescriptor *vd = [[MTLVertexDescriptor alloc] init];

    // attribute(0): float3 position (offset 0)
    vd.attributes[0].format = MTLVertexFormatFloat3;
    vd.attributes[0].offset = 0;
    vd.attributes[0].bufferIndex = 2;

    // attribute(1): float2 uv (offset 16)
    vd.attributes[1].format = MTLVertexFormatFloat2;
    vd.attributes[1].offset = 16;
    vd.attributes[1].bufferIndex = 2;

    // attribute(2): half4 color (offset 24)
    vd.attributes[2].format = MTLVertexFormatHalf4;
    vd.attributes[2].offset = 24;
    vd.attributes[2].bufferIndex = 2;

    // attribute(3): half3 normal (offset 32)
    vd.attributes[3].format = MTLVertexFormatHalf3;
    vd.attributes[3].offset = 32;
    vd.attributes[3].bufferIndex = 2;

    // attribute(4): uint blockTag (offset 40)
    vd.attributes[4].format = MTLVertexFormatUInt;
    vd.attributes[4].offset = 40;
    vd.attributes[4].bufferIndex = 2;

    vd.layouts[2].stride = 48;
    vd.layouts[2].stepFunction = MTLVertexStepFunctionPerVertex;
    vd.layouts[2].stepRate = 1;
    return vd;
}

static MTLCompileOptions *makeFastCompileOptions(void) {
    MTLCompileOptions *opts = [[MTLCompileOptions alloc] init];
    opts.preserveInvariance = NO;
    if (@available(macOS 15.0, *)) {
        opts.languageVersion = MTLLanguageVersion3_2;
        opts.mathMode = MTLMathModeFast;
        opts.mathFloatingPointFunctions = MTLMathFloatingPointFunctionsFast;
    } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        opts.fastMathEnabled = YES;
#pragma clang diagnostic pop
    }
    return opts;
}

static void initBinaryArchiveIfEnabled(void) {
    gBinaryArchive = nil;
    if (!gDevice || !gUseBinaryCache || !gCacheDir) return;
    if (@available(macOS 11.0, *)) {
        gArchiveURL = [NSURL fileURLWithPath:[gCacheDir stringByAppendingPathComponent:@"macshade_pipelines.metallib"]];
        MTLBinaryArchiveDescriptor *ad = [[MTLBinaryArchiveDescriptor alloc] init];
        if ([[NSFileManager defaultManager] fileExistsAtPath:gArchiveURL.path]) {
            ad.url = gArchiveURL;
        }
        NSError *err = nil;
        gBinaryArchive = [gDevice newBinaryArchiveWithDescriptor:ad error:&err];
        if (!gBinaryArchive && err) {
            NSLog(@"[MacShade] Binary archive unavailable (%@); continuing without disk cache.", err.localizedDescription);
        }
    }
}

int macshade_init(const char *cache_dir) {
    @autoreleasepool {
        gDevice = MTLCreateSystemDefaultDevice();
        if (!gDevice) return -1;

        gQueue = [gDevice newCommandQueue];
        if (!gQueue) return -2;

        gInFlightSem = dispatch_semaphore_create(MACSHADE_RING_SIZE);

        // Unified memory shared buffers, triple-buffered write-combined
        for (int i = 0; i < MACSHADE_RING_SIZE; i++) {
            gUniformRing[i] = [gDevice newBufferWithLength:sizeof(MacShadeUniforms)
                                                   options:MTLResourceStorageModeShared | MTLResourceCPUCacheModeWriteCombined];
        }
        memset(&gUniforms, 0, sizeof(gUniforms));
        gUniforms.exposure = 1.05f;
        gUniforms.lodStartDist = 80.0f;
        gUniforms.frameGenBlend = 0.50f;

        // Pre-allocate command buffer descriptor (zero per-frame allocations)
        gFastCmdDesc = [[MTLCommandBufferDescriptor alloc] init];
        gFastCmdDesc.retainedReferences = NO;
        gFastCmdDesc.errorOptions = MTLCommandBufferErrorOptionNone;

        // Pre-allocate reusable terrain render pass descriptor
        gTerrainRPD = [MTLRenderPassDescriptor renderPassDescriptor];
        gTerrainRPD.colorAttachments[0].loadAction = MTLLoadActionDontCare;
        gTerrainRPD.colorAttachments[0].storeAction = MTLStoreActionStore;
        gTerrainRPD.depthAttachment.loadAction = MTLLoadActionClear;
        gTerrainRPD.depthAttachment.clearDepth = 1.0;
        gTerrainRPD.depthAttachment.storeAction = MTLStoreActionDontCare;

        // Pre-allocate depth/stencil states for opaque HSR and cutout passes
        MTLDepthStencilDescriptor *dsd = [[MTLDepthStencilDescriptor alloc] init];
        dsd.depthCompareFunction = MTLCompareFunctionLess;
        dsd.depthWriteEnabled = YES;
        gOpaqueDepthState = [gDevice newDepthStencilStateWithDescriptor:dsd];

        dsd.depthCompareFunction = MTLCompareFunctionLessEqual;
        dsd.depthWriteEnabled = YES;
        gCutoutDepthState = [gDevice newDepthStencilStateWithDescriptor:dsd];

        // Pre-allocate linear atlas sampler
        MTLSamplerDescriptor *sd = [[MTLSamplerDescriptor alloc] init];
        sd.minFilter = MTLSamplerMinMagFilterLinear;
        sd.magFilter = MTLSamplerMinMagFilterLinear;
        sd.mipFilter = MTLSamplerMipFilterLinear;
        sd.sAddressMode = MTLSamplerAddressModeClampToEdge;
        sd.tAddressMode = MTLSamplerAddressModeClampToEdge;
        sd.maxAnisotropy = 1;
        gLinearSampler = [gDevice newSamplerStateWithDescriptor:sd];

        if (cache_dir) {
            gCacheDir = [NSString stringWithUTF8String:cache_dir];
            [[NSFileManager defaultManager] createDirectoryAtPath:gCacheDir
                                      withIntermediateDirectories:YES
                                                       attributes:nil
                                                            error:nil];
            initBinaryArchiveIfEnabled();
        }

        NSLog(@"[MacShade] Max-FPS Metal 3.2 initialized on %@ (UMA triple-buffered, Apple7+=%@)",
              gDevice.name, [gDevice supportsFamily:MTLGPUFamilyApple7] ? @"YES" : @"NO");
        return 0;
    }
}

void macshade_set_binary_cache_enabled(int32_t enabled) {
    gUseBinaryCache = (enabled != 0);
}

void macshade_set_framegen_mode(int32_t mode) {
    if (mode < 0) mode = 0;
    if (mode > 2) mode = 2;
    gFrameGenMode = (uint32_t)mode;
}

// 0 = Nominal, 1 = Fair, 2 = Serious, 3 = Critical
int32_t macshade_get_thermal_state(void) {
    return (int32_t)[[NSProcessInfo processInfo] thermalState];
}

int macshade_configure_scaler(int32_t out_width, int32_t out_height, float render_scale, int32_t enable_metalfx) {
    @autoreleasepool {
        if (!gDevice || out_width <= 0 || out_height <= 0) return -1;

        float scale = fmaxf(0.25f, fminf(1.0f, render_scale));
        NSUInteger ow = (NSUInteger)out_width;
        NSUInteger oh = (NSUInteger)out_height;
        NSUInteger iw = (NSUInteger)fmaxf(64.0f, roundf(out_width * scale));
        NSUInteger ih = (NSUInteger)fmaxf(64.0f, roundf(out_height * scale));

        if (ow == gOutWidth && oh == gOutHeight && iw == gInWidth && ih == gInHeight && gUpscaledTex != nil) {
            return 0;
        }

        gOutWidth = ow; gOutHeight = oh;
        gInWidth = iw; gInHeight = ih;

        // Omit ShaderWrite on gInternalColorTex so Apple M1 enables lossless delta color compression (DCC)
        gInternalColorTex = makePrivateTex(iw, ih, MTLPixelFormatBGRA8Unorm,
                                           MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead);

        // Memoryless depth on Apple Silicon TBDR: never written back to system RAM
        MTLTextureDescriptor *depthDesc = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatDepth32Float
                                                                                             width:iw
                                                                                            height:ih
                                                                                         mipmapped:NO];
        depthDesc.storageMode = MTLStorageModeMemoryless;
        depthDesc.usage = MTLTextureUsageRenderTarget;
        gInternalDepthTex = [gDevice newTextureWithDescriptor:depthDesc];

        MTLTextureUsage upscaledUsage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
        gUpscaledTex    = makePrivateTex(ow, oh, MTLPixelFormatBGRA8Unorm, upscaledUsage);
        gPrevFrameTex   = makePrivateTex(ow, oh, MTLPixelFormatBGRA8Unorm, upscaledUsage);
        gFrameGenOutTex = makePrivateTex(ow, oh, MTLPixelFormatBGRA8Unorm, MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite);

        if (gTerrainRPD) {
            gTerrainRPD.colorAttachments[0].texture = gInternalColorTex;
            gTerrainRPD.depthAttachment.texture = gInternalDepthTex;
        }

        gSpatialScaler = nil;
        if (enable_metalfx) {
            if (@available(macOS 13.0, *)) {
                if ([MTLFXSpatialScalerDescriptor supportsDevice:gDevice]) {
                    MTLFXSpatialScalerDescriptor *sd = [[MTLFXSpatialScalerDescriptor alloc] init];
                    sd.inputWidth = iw;
                    sd.inputHeight = ih;
                    sd.outputWidth = ow;
                    sd.outputHeight = oh;
                    sd.colorTextureFormat = MTLPixelFormatBGRA8Unorm;
                    sd.outputTextureFormat = MTLPixelFormatBGRA8Unorm;
                    sd.colorProcessingMode = MTLFXSpatialScalerColorProcessingModePerceptual;
                    gSpatialScaler = [sd newSpatialScalerWithDevice:gDevice];
                    NSLog(@"[MacShade] MetalFX Spatial ready: %lux%lu (%.0f%%) -> %lux%lu (DCC + memoryless depth)",
                          (unsigned long)iw, (unsigned long)ih, scale * 100.0f,
                          (unsigned long)ow, (unsigned long)oh);
                }
            }
        }
        return 0;
    }
}

int macshade_compile_pipelines(const char *pack_id,
                               const char *msl_source,
                               const char *vert_fn,
                               const char *opaque_frag_fn,
                               const char *cutout_frag_fn) {
    @autoreleasepool {
        if (!gDevice || !msl_source || !vert_fn || !opaque_frag_fn || !cutout_frag_fn) return -1;

        NSString *source = [NSString stringWithUTF8String:msl_source];
        MTLCompileOptions *opts = makeFastCompileOptions();

        NSError *error = nil;
        id<MTLLibrary> lib = [gDevice newLibraryWithSource:source options:opts error:&error];
        if (!lib) {
            NSLog(@"[MacShade] Metal compile error for '%s': %@",
                  pack_id ? pack_id : "unknown", error.localizedDescription);
            return -2;
        }

        id<MTLFunction> vFn = [lib newFunctionWithName:[NSString stringWithUTF8String:vert_fn]];
        id<MTLFunction> oFn = [lib newFunctionWithName:[NSString stringWithUTF8String:opaque_frag_fn]];
        id<MTLFunction> cFn = [lib newFunctionWithName:[NSString stringWithUTF8String:cutout_frag_fn]];
        if (!vFn || !oFn || !cFn) return -3;

        MTLVertexDescriptor *vd = makeTerrainVertexDescriptor();

        // 1. Opaque HSR pipeline (blending OFF — maximum TBDR Hidden Surface Removal speed)
        MTLRenderPipelineDescriptor *od = [[MTLRenderPipelineDescriptor alloc] init];
        od.vertexFunction = vFn;
        od.fragmentFunction = oFn;
        od.vertexDescriptor = vd;
        od.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
        od.colorAttachments[0].blendingEnabled = NO;
        od.colorAttachments[0].writeMask = MTLColorWriteMaskAll;
        od.depthAttachmentPixelFormat = MTLPixelFormatDepth32Float;
        od.inputPrimitiveTopology = MTLPrimitiveTopologyClassTriangle;
        if (@available(macOS 11.0, *)) {
            if (gBinaryArchive) {
                od.binaryArchives = @[gBinaryArchive];
            }
        }
        id<MTLRenderPipelineState> opaquePSO = [gDevice newRenderPipelineStateWithDescriptor:od error:&error];
        if (!opaquePSO) {
            NSLog(@"[MacShade] Opaque PSO error: %@", error.localizedDescription);
            return -4;
        }

        // 2. Cutout/Water pipeline (blending ON)
        MTLRenderPipelineDescriptor *cd = [[MTLRenderPipelineDescriptor alloc] init];
        cd.vertexFunction = vFn;
        cd.fragmentFunction = cFn;
        cd.vertexDescriptor = vd;
        cd.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
        cd.colorAttachments[0].blendingEnabled = YES;
        cd.colorAttachments[0].writeMask = MTLColorWriteMaskAll;
        cd.colorAttachments[0].sourceRGBBlendFactor = MTLBlendFactorSourceAlpha;
        cd.colorAttachments[0].destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
        cd.colorAttachments[0].sourceAlphaBlendFactor = MTLBlendFactorOne;
        cd.colorAttachments[0].destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
        cd.depthAttachmentPixelFormat = MTLPixelFormatDepth32Float;
        cd.inputPrimitiveTopology = MTLPrimitiveTopologyClassTriangle;
        if (@available(macOS 11.0, *)) {
            if (gBinaryArchive) {
                cd.binaryArchives = @[gBinaryArchive];
            }
        }
        id<MTLRenderPipelineState> cutoutPSO = [gDevice newRenderPipelineStateWithDescriptor:cd error:&error];
        if (!cutoutPSO) {
            NSLog(@"[MacShade] Cutout PSO error: %@", error.localizedDescription);
            return -5;
        }

        // Persist newly compiled pipeline binaries for faster subsequent startups/reloads
        if (@available(macOS 11.0, *)) {
            if (gBinaryArchive && gArchiveURL) {
                [gBinaryArchive addRenderPipelineFunctionsWithDescriptor:od error:nil];
                [gBinaryArchive addRenderPipelineFunctionsWithDescriptor:cd error:nil];
                [gBinaryArchive serializeToURL:gArchiveURL error:nil];
            }
        }

        gActiveLibrary = lib;
        gOpaquePipeline = opaquePSO;
        gCutoutPipeline = cutoutPSO;
        NSLog(@"[MacShade] Compiled opaque (HSR/no-blend) + cutout Metal 3.2 pipelines for '%s'.",
              pack_id ? pack_id : "unknown");
        return 0;
    }
}

int macshade_compile_framegen(const char *msl_source) {
    @autoreleasepool {
        if (!gDevice || !msl_source) return -1;

        NSString *source = [NSString stringWithUTF8String:msl_source];
        MTLCompileOptions *opts = makeFastCompileOptions();

        NSError *error = nil;
        id<MTLLibrary> lib = [gDevice newLibraryWithSource:source options:opts error:&error];
        if (!lib) {
            NSLog(@"[MacShade] Frame-gen compile error: %@", error.localizedDescription);
            return -2;
        }

        id<MTLFunction> fn = [lib newFunctionWithName:@"ms_framegen_interpolate"];
        if (!fn) return -3;

        gFrameGenPipeline = [gDevice newComputePipelineStateWithFunction:fn error:&error];
        if (!gFrameGenPipeline) {
            NSLog(@"[MacShade] Frame-gen PSO error: %@", error.localizedDescription);
            return -4;
        }
        return 0;
    }
}

void macshade_begin_frame(void) {
    if (gInFlightSem) {
        dispatch_semaphore_wait(gInFlightSem, DISPATCH_TIME_FOREVER);
    }
}

void macshade_signal_frame_done(id<MTLCommandBuffer> cmdBuf) {
    if (!cmdBuf || !gInFlightSem) return;
    dispatch_semaphore_t sem = gInFlightSem;
    [cmdBuf addCompletedHandler:^(__unused id<MTLCommandBuffer> cb) {
        dispatch_semaphore_signal(sem);
    }];
}

void macshade_update_frame_uniforms(float time_sec,
                                    float sun_dx, float sun_dy, float sun_dz,
                                    float sky_r, float sky_g, float sky_b,
                                    float sun_r, float sun_g, float sun_b,
                                    float exposure,
                                    float lod_start_dist,
                                    float fog_inv_range, float fog_bias, float fog_strength,
                                    float framegen_blend,
                                    int32_t flags) {
    gUniforms.timeSec = time_sec;
    gUniforms.sunDirX = sun_dx; gUniforms.sunDirY = sun_dy; gUniforms.sunDirZ = sun_dz;
    gUniforms.skyR = sky_r; gUniforms.skyG = sky_g; gUniforms.skyB = sky_b;
    gUniforms.sunR = sun_r; gUniforms.sunG = sun_g; gUniforms.sunB = sun_b;
    gUniforms.exposure = exposure;
    gUniforms.lodStartDist = lod_start_dist;
    gUniforms.fogInvRange = fog_inv_range;
    gUniforms.fogBias = fog_bias;
    gUniforms.fogStrength = fog_strength;
    gUniforms.frameGenBlend = framegen_blend;
    gUniforms.flags = (uint32_t)flags;

    gRingIndex = (gRingIndex + 1) % MACSHADE_RING_SIZE;
    id<MTLBuffer> buf = gUniformRing[gRingIndex];
    if (buf) {
        memcpy([buf contents], &gUniforms, sizeof(MacShadeUniforms));
    }
}

// O(1) zero-copy ping-pong between previous and current upscaled history textures (zero RAM traffic!)
void macshade_swap_framegen_history(void) {
    id<MTLTexture> tmp = gPrevFrameTex;
    gPrevFrameTex = gUpscaledTex;
    gUpscaledTex = tmp;
}

id<MTLBuffer> macshade_get_current_uniform_buffer(void) {
    return gUniformRing[gRingIndex];
}

id<MTLDepthStencilState> macshade_get_opaque_depth_state(void) {
    return gOpaqueDepthState;
}

id<MTLDepthStencilState> macshade_get_cutout_depth_state(void) {
    return gCutoutDepthState;
}

id<MTLSamplerState> macshade_get_linear_sampler(void) {
    return gLinearSampler;
}

// Zero-allocation cached render-pass descriptor: DontCare on depth store & color load saves M1 bandwidth
MTLRenderPassDescriptor *macshade_begin_terrain_pass(void) {
    if (!gTerrainRPD) return nil;
    gTerrainRPD.colorAttachments[0].texture = gInternalColorTex;
    gTerrainRPD.depthAttachment.texture = gInternalDepthTex;
    return gTerrainRPD;
}

id<MTLCommandBuffer> macshade_new_fast_command_buffer(void) {
    if (!gQueue || !gFastCmdDesc) return nil;
    return [gQueue commandBufferWithDescriptor:gFastCmdDesc];
}

void macshade_encode_upscale(id<MTLCommandBuffer> cmdBuf) {
    if (!cmdBuf || !gSpatialScaler || !gInternalColorTex || !gUpscaledTex) return;
    gSpatialScaler.colorTexture = gInternalColorTex;
    gSpatialScaler.outputTexture = gUpscaledTex;
    [gSpatialScaler encodeToCommandBuffer:cmdBuf];
}

void macshade_encode_framegen(id<MTLCommandBuffer> cmdBuf, float blend) {
    if (!cmdBuf || !gFrameGenPipeline || !gPrevFrameTex || !gUpscaledTex || !gFrameGenOutTex) return;

    MacShadeFrameGenParams params;
    params.blend = blend;
    params.mode = gFrameGenMode;

    id<MTLComputeCommandEncoder> enc = [cmdBuf computeCommandEncoder];
    [enc setComputePipelineState:gFrameGenPipeline];
    [enc setTexture:gPrevFrameTex atIndex:0];
    [enc setTexture:gUpscaledTex atIndex:1];
    [enc setTexture:gFrameGenOutTex atIndex:2];
    [enc setBytes:&params length:sizeof(params) atIndex:0];

    // 16x8 = 128 threads (4 exact 32-wide SIMD groups on Apple M1)
    MTLSize tg = MTLSizeMake(16, 8, 1);
    if ([gDevice supportsFamily:MTLGPUFamilyApple7]) {
        MTLSize grid = MTLSizeMake(gOutWidth, gOutHeight, 1);
        [enc dispatchThreads:grid threadsPerThreadgroup:tg];
    } else {
        MTLSize grid = MTLSizeMake((gOutWidth + 15) / 16, (gOutHeight + 7) / 8, 1);
        [enc dispatchThreadgroups:grid threadsPerThreadgroup:tg];
    }
    [enc endEncoding];
}

void macshade_shutdown(void) {
    @autoreleasepool {
        gSpatialScaler = nil;
        gFrameGenPipeline = nil;
        gOpaquePipeline = nil;
        gCutoutPipeline = nil;
        gActiveLibrary = nil;
        gBinaryArchive = nil;
        gArchiveURL = nil;
        gOpaqueDepthState = nil;
        gCutoutDepthState = nil;
        gLinearSampler = nil;
        gFastCmdDesc = nil;
        gTerrainRPD = nil;
        gInternalColorTex = nil;
        gInternalDepthTex = nil;
        gPrevFrameTex = nil;
        gUpscaledTex = nil;
        gFrameGenOutTex = nil;
        for (int i = 0; i < MACSHADE_RING_SIZE; i++) gUniformRing[i] = nil;
        gInFlightSem = nil;
        gQueue = nil;
        gDevice = nil;
        gCacheDir = nil;
    }
}
