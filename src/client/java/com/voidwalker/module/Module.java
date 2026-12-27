package com.voidwalker.module;

import net.minecraft.client.Minecraft;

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

    public Module(String name, String description, Category category) {
        this.name = name;
        this.description = description;
        this.category = category;
    }

    public String getName() { return name; }
    public String getDescription() { return description; }
    public Category getCategory() { return category; }
    public int getKeybind() { return keybind; }
    public void setKeybind(int k) { this.keybind = k; }
    public boolean isEnabled() { return enabled; }

    public void toggle() {
        enabled = !enabled;
        if (enabled) onEnable(); else onDisable();
    }

    public void setEnabled(boolean e) {
        if (enabled == e) return;
        enabled = e;
        if (enabled) onEnable(); else onDisable();
    }

    public void checkKeybind() {
        if (keybind == 0) return;
        Minecraft mc = Minecraft.getInstance();
        if (mc.getWindow() == null) return;
        boolean down = com.mojang.blaze3d.platform.InputConstants.isKeyDown(mc.getWindow(), keybind);
        if (down && !keyPressed) toggle();
        keyPressed = down;
    }

    protected void onEnable() {}
    protected void onDisable() {}
    public void onTick() {}
    public void onRender2D(int width, int height) {}
    public void onRender3D(float partialTick) {}
    public String getHudInfo() { return ""; }
    public List<Setting> getSettings() { return List.of(); }

    public abstract static class Setting {
        private final String name;
        protected Setting(String name) { this.name = name; }
        public String getName() { return name; }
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
            this.step = step;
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

        public int getIndex() { return Math.max(0, Math.min(modes.size() - 1, getter.getAsInt())); }
        public String getMode() { return modes.get(getIndex()); }
        public void cycle() { setter.accept((getIndex() + 1) % modes.size()); }
        public void setIndex(int index) { setter.accept(Math.floorMod(index, modes.size())); }
        public List<String> getModes() { return modes; }
    }
}
