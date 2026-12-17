package dev.macshade;

import com.google.gson.Gson;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public record ShaderPack(
        String id,
        String name,
        String version,
        String target,
        String metalSourceFile,
        String vertexFunction,
        String opaqueFragmentFunction,
        String cutoutFragmentFunction,
        Path rootDir
) {
    private static final Gson GSON = new Gson();

    private record Manifest(
            String id,
            String name,
            String version,
            String target,
            String metalSource,
            String vertexFunction,
            String opaqueFragmentFunction,
            String cutoutFragmentFunction
    ) {}

    public static ShaderPack loadFromDir(Path dir) throws IOException {
        Path manifestPath = dir.resolve("shaderpack.json");
        if (!Files.exists(manifestPath)) {
            throw new IOException("Missing shaderpack.json in " + dir);
        }
        Manifest m = GSON.fromJson(Files.readString(manifestPath), Manifest.class);
        return new ShaderPack(
                m.id != null ? m.id : dir.getFileName().toString(),
                m.name != null ? m.name : dir.getFileName().toString(),
                m.version != null ? m.version : "1.0.0",
                m.target != null ? m.target : "macos-arm64-metal3",
                m.metalSource != null ? m.metalSource : "terrain.metal",
                m.vertexFunction != null ? m.vertexFunction : "ms_terrain_vert",
                m.opaqueFragmentFunction != null ? m.opaqueFragmentFunction : "ms_terrain_opaque_frag",
                m.cutoutFragmentFunction != null ? m.cutoutFragmentFunction : "ms_terrain_cutout_frag",
                dir
        );
    }

    public String readMetalSource() throws IOException {
        return Files.readString(rootDir.resolve(metalSourceFile));
    }
}
