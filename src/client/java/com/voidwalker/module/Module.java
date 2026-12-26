package com.voidwalker.module;

import net.minecraft.client.Minecraft;
import org.lwjgl.glfw.GLFW;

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
        boolean down = com.mojang.blaze3d.platform.InputConstants.isKeyDown(
            mc.getWindow().getWindow(), keybind);
        if (down && !keyPressed) toggle();
        keyPressed = down;
    }
    protected void onEnable() {}
    protected void onDisable() {}
    public void onTick() {}
    public void onRender2D(int width, int height) {}
    public void onRender3D(float partialTick) {}
    public String getHudInfo() { return ""; }
}
