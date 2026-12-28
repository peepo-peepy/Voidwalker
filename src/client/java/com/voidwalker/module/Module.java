package com.voidwalker.module;

import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonPrimitive;
import net.minecraft.client.Minecraft;

import java.util.ArrayList;
import java.util.List;
import java.util.function.BooleanSupplier;
import java.util.function.Consumer;
import java.util.function.DoubleConsumer;
import java.util.function.DoubleSupplier;
import java.util.function.IntConsumer;
import java.util.function.IntSupplier;

public abstract class Module {
    protected final Minecraft mc = Minecraft.getInstance();
    private final String name;
    private final String description;
    private final Category category;
    private int keybind = 0;
    private boolean enabled;
    private boolean keyPressed;
    private final List<Setting> settings = new ArrayList<>();

    public Module(String name, String description, Category category) {
        this.name = name;
        this.description = description;
        this.category = category;
    }

    public String getName() { return name; }
    public String getDescription() { return description; }
    public Category getCategory() { return category; }
    public int getKeybind() { return keybind; }
    public void setKeybind(int key) { this.keybind = key; }
    public boolean isEnabled() { return enabled; }

    public void toggle() {
        enabled = !enabled;
        if (enabled) onEnable(); else onDisable();
    }

    public void setEnabled(boolean state) {
        if (enabled == state) return;
        enabled = state;
        if (enabled) onEnable(); else onDisable();
    }

    public void checkKeybind() {
        if (keybind == 0) return;
        if (mc.getWindow() == null) return;
        boolean down = com.mojang.blaze3d.platform.InputConstants.isKeyDown(mc.getWindow(), keybind);
        if (down && !keyPressed) toggle();
        keyPressed = down;
    }

    protected <T extends Setting> T add(T setting) {
        settings.add(setting);
        return setting;
    }

    public List<Setting> getSettings() { return settings; }

    protected void onEnable() {}
    protected void onDisable() {}
    public void onTick() {}
    public void onRender2D(int width, int height) {}
    public void onRender3D(float partialTick) {}
    public String getHudInfo() { return ""; }

    public JsonObject serialize() {
        JsonObject out = new JsonObject();
        out.addProperty("enabled", enabled);
        out.addProperty("keybind", keybind);
        JsonObject values = new JsonObject();
        for (Setting setting : settings) {
            values.add(setting.getName(), setting.toJson());
        }
        out.add("settings", values);
        return out;
    }

    public void deserialize(JsonObject in) {
        if (in == null) return;
        if (in.has("keybind")) setKeybind(in.get("keybind").getAsInt());
        if (in.has("settings") && in.get("settings").isJsonObject()) {
            JsonObject values = in.getAsJsonObject("settings");
            for (Setting setting : settings) {
                if (values.has(setting.getName())) {
                    try {
                        setting.fromJson(values.get(setting.getName()));
                    } catch (Throwable ignored) {}
                }
            }
        }
        if (in.has("enabled")) setEnabled(in.get("enabled").getAsBoolean());
    }

    public abstract static class Setting {
        private final String name;
        protected Setting(String name) { this.name = name; }
        public String getName() { return name; }
        public abstract JsonElement toJson();
        public abstract void fromJson(JsonElement element);
    }

    public static final class NumberSetting extends Setting {
        private final double min;
        private final double max;
        private final double step;
        private final DoubleSupplier getter;
        private final DoubleConsumer setter;

        public NumberSetting(String name, double min, double max, double step,
                             DoubleSupplier getter, DoubleConsumer setter) {
            super(name);
            this.min = min;
            this.max = max;
            this.step = step > 0 ? step : 1.0;
            this.getter = getter;
            this.setter = setter;
        }

        public double getMin() { return min; }
        public double getMax() { return max; }
        public double getStep() { return step; }
        public double getValue() { return getter.getAsDouble(); }

        public void setValue(double value) {
            double clamped = Math.max(min, Math.min(max, value));
            double stepped = min + Math.round((clamped - min) / step) * step;
            setter.accept(Math.max(min, Math.min(max, stepped)));
        }

        @Override public JsonElement toJson() { return new JsonPrimitive(getValue()); }

        @Override public void fromJson(JsonElement element) {
            if (element != null && element.isJsonPrimitive()) setValue(element.getAsDouble());
        }
    }

    public static final class BoolSetting extends Setting {
        private final BooleanSupplier getter;
        private final Consumer<Boolean> setter;

        public BoolSetting(String name, BooleanSupplier getter, Consumer<Boolean> setter) {
            super(name);
            this.getter = getter;
            this.setter = setter;
        }

        public boolean getValue() { return getter.getAsBoolean(); }
        public void setValue(boolean value) { setter.accept(value); }
        public void toggle() { setter.accept(!getter.getAsBoolean()); }

        @Override public JsonElement toJson() { return new JsonPrimitive(getValue()); }

        @Override public void fromJson(JsonElement element) {
            if (element != null && element.isJsonPrimitive()) setValue(element.getAsBoolean());
        }
    }

    public static final class ModeSetting extends Setting {
        private final List<String> modes;
        private final IntSupplier getter;
        private final IntConsumer setter;

        public ModeSetting(String name, List<String> modes, IntSupplier getter, IntConsumer setter) {
            super(name);
            this.modes = modes;
            this.getter = getter;
            this.setter = setter;
        }

        public int getIndex() {
            if (modes.isEmpty()) return 0;
            return Math.max(0, Math.min(modes.size() - 1, getter.getAsInt()));
        }

        public String getMode() {
            return modes.isEmpty() ? "" : modes.get(getIndex());
        }

        public List<String> getModes() { return modes; }

        public void cycle() {
            if (modes.isEmpty()) return;
            setter.accept((getIndex() + 1) % modes.size());
        }

        public void setIndex(int index) {
            if (modes.isEmpty()) return;
            setter.accept(Math.floorMod(index, modes.size()));
        }

        @Override public JsonElement toJson() { return new JsonPrimitive(getMode()); }

        @Override public void fromJson(JsonElement element) {
            if (element != null && element.isJsonPrimitive()) {
                int index = modes.indexOf(element.getAsString());
                if (index >= 0) setIndex(index);
            }
        }
    }
}
