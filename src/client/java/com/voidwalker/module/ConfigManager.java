package com.voidwalker.module;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import net.fabricmc.loader.api.FabricLoader;

import java.nio.file.Files;
import java.nio.file.Path;

public final class ConfigManager {
    private static final Gson GSON = new GsonBuilder().setPrettyPrinting().create();

    private ConfigManager() {}

    private static Path path() {
        return FabricLoader.getInstance().getConfigDir().resolve("voidwalker.json");
    }

    public static void save(ModuleManager manager) {
        try {
            JsonObject root = new JsonObject();
            root.addProperty("version", "1.0.0");
            JsonObject modules = new JsonObject();
            for (Module module : manager.getModules()) {
                modules.add(module.getName(), module.serialize());
            }
            root.add("modules", modules);
            Files.writeString(path(), GSON.toJson(root));
        } catch (Throwable ignored) {}
    }

    public static void load(ModuleManager manager) {
        try {
            Path file = path();
            if (!Files.exists(file)) return;
            JsonObject root = JsonParser.parseString(Files.readString(file)).getAsJsonObject();
            if (!root.has("modules")) return;
            JsonObject modules = root.getAsJsonObject("modules");
            for (Module module : manager.getModules()) {
                if (modules.has(module.getName())) {
                    try {
                        module.deserialize(modules.getAsJsonObject(module.getName()));
                    } catch (Throwable ignored) {}
                }
            }
        } catch (Throwable ignored) {}
    }
}
