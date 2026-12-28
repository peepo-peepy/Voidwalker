package com.voidwalker.gui;

import com.voidwalker.VoidwalkerClient;
import com.voidwalker.module.Module;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;

import java.util.ArrayList;
import java.util.List;

/** Vape-style arraylist: right-aligned lines with an accent bar on the right. */
public class Hud {
    private static class Entry {
        final Module module;
        float y = -1f;
        float appear = 0f;
        Entry(Module m) { this.module = m; }
    }

    private static final int ACCENT = 0xFF06A17E;
    private static final int TEXT = 0xFFFFFFFF;
    private static final int VALUE = 0xFFA3A3A3;

    private final List<Entry> entries = new ArrayList<>();
    private long lastFrame = System.nanoTime();

    public void render(GuiGraphics g) {
        Minecraft mc = Minecraft.getInstance();
        if (mc.player == null || mc.options.hideGui) return;

        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        int sw = g.guiWidth();

        List<Module> active = new ArrayList<>();
        for (Module m : VoidwalkerClient.moduleManager.getModules()) {
            if (m.isEnabled()) active.add(m);
        }

        entries.removeIf(e -> !e.module.isEnabled());
        for (Module m : active) {
            boolean exists = false;
            for (Entry e : entries) if (e.module == m) { exists = true; break; }
            if (!exists) entries.add(new Entry(m));
        }

        entries.sort((a, b) -> Integer.compare(widthOf(mc, b.module), widthOf(mc, a.module)));

        int targetY = 4;
        for (Entry e : entries) {
            if (e.y < 0) e.y = targetY;
            else e.y = approach(e.y, targetY, dt * 14f);
            e.appear = approach(e.appear, 1f, dt * 10f);
            targetY += 11;
        }

        for (Entry e : entries) {
            String name = e.module.getName();
            String info = e.module.getHudInfo();
            int w = widthOf(mc, e.module);
            float slide = (1f - e.appear) * 40f;
            int x = (int) (sw - w - 6 + slide);
            int y = (int) e.y;
            int a = (int) (255 * e.appear);

            g.drawString(mc.font, name, x, y, withAlpha(TEXT, a), true);
            if (!info.isEmpty()) {
                int nameW = mc.font.width(name) + 4;
                g.drawString(mc.font, info, x + nameW, y, withAlpha(VALUE, a), true);
            }
            g.fill(sw - 3, y - 1, sw - 1, y + 9, withAlpha(ACCENT, a));
        }
    }

    private static int widthOf(Minecraft mc, Module m) {
        String info = m.getHudInfo();
        return mc.font.width(m.getName()) + (info.isEmpty() ? 0 : 4 + mc.font.width(info));
    }

    private static float approach(float cur, float target, float step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static int withAlpha(int color, int alpha) {
        return (alpha << 24) | (color & 0xFFFFFF);
    }
}
