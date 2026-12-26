package com.voidwalker.gui;

import com.voidwalker.Voidwalker;
import com.voidwalker.module.Module;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;

import java.util.ArrayList;
import java.util.List;

public class Hud {
    private static class Entry {
        final Module module;
        float y = -1f;
        float targetY = 0f;
        float appear = 0f;
        Entry(Module m) { this.module = m; }
    }

    private final List<Entry> entries = new ArrayList<>();
    private long lastFrame = System.nanoTime();

    public void render(GuiGraphics g, float partialTick) {
        Minecraft mc = Minecraft.getInstance();
        if (mc.player == null || mc.options.hideGui) return;

        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        int sw = g.guiWidth();

        g.drawString(mc.font, "voidwalker", 4, 4, 0xFF00FF88);

        List<Module> active = new ArrayList<>();
        for (Module m : Voidwalker.moduleManager.getModules()) {
            if (m.isEnabled()) active.add(m);
        }

        entries.removeIf(e -> !e.module.isEnabled());
        for (Module m : active) {
            boolean exists = false;
            for (Entry e : entries) if (e.module == m) { exists = true; break; }
            if (!exists) entries.add(new Entry(m));
        }

        entries.sort((a, b) -> Integer.compare(
            mc.font.width(lineOf(b.module)),
            mc.font.width(lineOf(a.module))
        ));

        int targetY = 4;
        for (Entry e : entries) {
            e.targetY = targetY;
            if (e.y < 0) e.y = targetY;
            else         e.y = approach(e.y, e.targetY, dt * 12f);
            e.appear = approach(e.appear, 1f, dt * 8f);
            targetY += 12;
        }

        for (Entry e : entries) {
            String line = lineOf(e.module);
            int w = mc.font.width(line);
            float slideX = (1f - e.appear) * 100f;
            int x = (int)(sw - w - 6 + slideX);
            int y = (int)e.y;
            float a = e.appear;

            g.fill(sw - 3, y, sw - 1, y + 9, withAlpha(0xFF00FF88, a));
            g.drawString(mc.font, line, x, y, withAlpha(0xFFFFFFFF, a));
        }
    }

    private static String lineOf(Module m) {
        String info = m.getHudInfo();
        return info.isEmpty() ? m.getName() : m.getName() + " " + info;
    }

    private static float approach(float cur, float target, float step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static int withAlpha(int color, float alpha) {
        int a = (int)(((color >> 24) & 0xFF) * alpha);
        return (a << 24) | (color & 0x00FFFFFF);
    }
}
