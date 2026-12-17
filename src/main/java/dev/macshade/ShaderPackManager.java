package dev.macshade;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Stream;

public final class ShaderPackManager {
    private final Path packsDir;
    private ShaderPack activePack;

    public ShaderPackManager(Path gameDir) {
        this.packsDir = gameDir.resolve("macshade_packs");
    }

    public Path packsDir() { return packsDir; }
    public ShaderPack activePack() { return activePack; }

    public void ensureDefaultPackInstalled() {
        Path defaultDir = packsDir.resolve("default_m1");
        try {
            Files.createDirectories(defaultDir);
            copyResourceIfMissing("/assets/macshade/default_pack/shaderpack.json", defaultDir.resolve("shaderpack.json"));
            copyResourceIfMissing("/assets/macshade/default_pack/terrain.metal", defaultDir.resolve("terrain.metal"));
            copyResourceIfMissing("/assets/macshade/default_pack/framegen.metal", defaultDir.resolve("framegen.metal"));
        } catch (IOException e) {
            MacShadeClient.LOGGER.warn("Could not extract default_m1 shader pack: {}", e.getMessage());
        }
    }

    private void copyResourceIfMissing(String resourcePath, Path target) throws IOException {
        if (Files.exists(target)) return;
        try (InputStream in = ShaderPackManager.class.getResourceAsStream(resourcePath)) {
            if (in != null) {
                Files.copy(in, target, StandardCopyOption.REPLACE_EXISTING);
            }
        }
    }

    public List<ShaderPack> discoverPacks() {
        List<ShaderPack> packs = new ArrayList<>();
        if (!Files.isDirectory(packsDir)) return packs;

        try (Stream<Path> stream = Files.list(packsDir)) {
            stream.filter(Files::isDirectory).forEach(dir -> {
                try {
                    packs.add(ShaderPack.loadFromDir(dir));
                } catch (IOException e) {
                    MacShadeClient.LOGGER.warn("Skipping invalid pack {}: {}", dir.getFileName(), e.getMessage());
                }
            });
        } catch (IOException e) {
            MacShadeClient.LOGGER.error("Failed scanning macshade_packs: {}", e.getMessage());
        }
        return packs;
    }

    public boolean loadAndCompile(String packId, MetalBridge bridge) {
        for (ShaderPack pack : discoverPacks()) {
            if (pack.id().equals(packId)) {
                try {
                    String msl = pack.readMetalSource();
                    boolean ok = bridge.compilePipelines(
                            pack.id(),
                            msl,
                            pack.vertexFunction(),
                            pack.opaqueFragmentFunction(),
                            pack.cutoutFragmentFunction()
                    );
                    Path frameGenPath = pack.rootDir().resolve("framegen.metal");
                    if (ok && Files.exists(frameGenPath)) {
                        bridge.compileFrameGenKernel(Files.readString(frameGenPath));
                    }
                    if (ok) {
                        this.activePack = pack;
                        MacShadeClient.LOGGER.info("MacShade compiled Metal 3 pipelines (opaque HSR + cutout) for '{}'", pack.name());
                    }
                    return ok;
                } catch (IOException e) {
                    MacShadeClient.LOGGER.error("Failed reading pack '{}': {}", packId, e.getMessage());
                    return false;
                }
            }
        }
        MacShadeClient.LOGGER.warn("Shader pack '{}' not found in {}", packId, packsDir);
        return false;
    }
}
