#!/usr/bin/env bash
# gui domain — ClickGUI + Hud + font override, sourced by gen/main.sh

echo "  [gui] generating ClickGUI + Hud + font config..."

# ─────────────────────────────────────────────────────────
# Font: replace MC default with sans-serif TTF
# User must drop a TTF at assets/minecraft/font/inter.ttf once
# (e.g. Inter-Regular.ttf renamed). Without it MC logs a
# warning and falls back to the built-in pixel font.
# ─────────────────────────────────────────────────────────
emit src/main/resources/assets/minecraft/font/default.json <<'EOF'
{
  "providers": [
    {
      "type": "ttf",
      "file": "minecraft:inter.ttf",
      "size": 11.0,
      "oversample": 2.0
    }
  ]
}
EOF

emit src/main/java/com/voidwalker/gui/ClickGUI.java <<'EOF'
package com.voidwalker.gui;

import com.voidwalker.Voidwalker;
import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.network.chat.Component;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class ClickGUI extends Screen {
    // Layout — fits 683x384 (10.9" laptop at 2x GUI scale)
    private static final int SIDEBAR_W = 100;
    private static final int SIDEBAR_H = 250;
    private static final int PANEL_W   = 200;
    private static final int ROW_H     = 16;
    private static final int HEADER_H  = 22;
    private static final int PADDING   = 6;
    private static final int GAP       = 4;

    // Palette
    private static final int BG_SIDEBAR = 0xEE0E0E12;
    private static final int BG_PANEL   = 0xEE14141A;
    private static final int BG_HEADER  = 0xEE1A1A22;
    private static final int ACCENT     = 0xFF00FF88;
    private static final int TEXT       = 0xFFFFFFFF;
    private static final int TEXT_DIM   = 0xFF888899;
    private static final int HOVER      = 0x22FFFFFF;
    private static final int TRACK_OFF  = 0xFF2A2A33;

    private Category panelCategory = null;
    private long lastFrame = System.nanoTime();
    private float openProgress = 0f;
    private float panelProgress = 0f;
    private final Map<Module, Float> toggleAnim = new HashMap<>();

    public ClickGUI() {
        super(Component.literal("Voidwalker"));
    }

    @Override
    protected void init() {
        super.init();
        openProgress = 0f;
        panelProgress = 0f;
        lastFrame = System.nanoTime();
        if (panelCategory == null) panelCategory = Category.COMBAT;
    }

    @Override
    public void render(GuiGraphics g, int mouseX, int mouseY, float partial) {
        this.renderBackground(g);

        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        openProgress = approach(openProgress, 1f, dt * 6f);

        int sw = g.guiWidth();
        int sh = g.guiHeight();
        int totalW = SIDEBAR_W + GAP + PANEL_W;
        int x0 = (sw - totalW) / 2;
        int y0 = (sh - SIDEBAR_H) / 2;

        renderSidebar(g, x0, y0, mouseX, mouseY, openProgress);

        if (panelCategory != null) {
            panelProgress = approach(panelProgress, 1f, dt * 10f);
            renderPanel(g, x0 + SIDEBAR_W + GAP, y0, mouseX, mouseY, dt,
                        openProgress * panelProgress);
        }

        super.render(g, mouseX, mouseY, partial);
    }

    private void renderSidebar(GuiGraphics g, int x, int y, int mx, int my, float alpha) {
        g.fill(x, y, x + SIDEBAR_W, y + SIDEBAR_H, withAlpha(BG_SIDEBAR, alpha));
        g.fill(x, y, x + SIDEBAR_W, y + HEADER_H, withAlpha(BG_HEADER, alpha));
        g.drawString(this.font, "voidwalker", x + PADDING, y + 7, withAlpha(ACCENT, alpha));

        int rowY = y + HEADER_H + 2;
        for (Category cat : Category.values()) {
            boolean hover = isHover(mx, my, x, rowY, SIDEBAR_W, ROW_H);
            boolean active = cat == panelCategory;

            if (hover)
                g.fill(x + 2, rowY, x + SIDEBAR_W - 2, rowY + ROW_H, withAlpha(HOVER, alpha));
            if (active)
                g.fill(x + 2, rowY + 3, x + 4, rowY + ROW_H - 3, withAlpha(ACCENT, alpha));

            int color = active ? withAlpha(ACCENT, alpha)
                      : hover  ? withAlpha(TEXT, alpha)
                      :          withAlpha(TEXT_DIM, alpha);
            g.drawString(this.font, cat.display, x + PADDING + 4, rowY + 4, color);
            rowY += ROW_H;
        }
    }

    private void renderPanel(GuiGraphics g, int x, int y, int mx, int my, float dt, float alpha) {
        List<Module> mods = Voidwalker.moduleManager.getByCategory(panelCategory);
        int panelH = HEADER_H + mods.size() * ROW_H + PADDING;

        g.fill(x, y, x + PANEL_W, y + panelH, withAlpha(BG_PANEL, alpha));
        g.fill(x, y, x + PANEL_W, y + HEADER_H, withAlpha(BG_HEADER, alpha));
        g.drawString(this.font, panelCategory.display, x + PADDING, y + 7,
                     withAlpha(TEXT, alpha));

        int rowY = y + HEADER_H;
        for (Module m : mods) {
            boolean hover = isHover(mx, my, x, rowY, PANEL_W, ROW_H);
            if (hover)
                g.fill(x, rowY, x + PANEL_W, rowY + ROW_H, withAlpha(HOVER, alpha));

            g.drawString(this.font, m.getName(), x + PADDING, rowY + 4,
                m.isEnabled() ? withAlpha(TEXT, alpha) : withAlpha(TEXT_DIM, alpha));

            // animated toggle switch
            float cur    = toggleAnim.getOrDefault(m, m.isEnabled() ? 1f : 0f);
            float target = m.isEnabled() ? 1f : 0f;
            float next   = approach(cur, target, dt * 10f);
            toggleAnim.put(m, next);

            int tw = 16, th = 8;
            int tx = x + PANEL_W - tw - PADDING;
            int ty = rowY + (ROW_H - th) / 2;

            g.fill(tx, ty, tx + tw, ty + th, withAlpha(TRACK_OFF, alpha));
            int fillW = (int)(tw * next);
            if (fillW > 0)
                g.fill(tx, ty, tx + fillW, ty + th, withAlpha(ACCENT, alpha));
            int knobX = tx + (int)((tw - th) * next);
            g.fill(knobX, ty, knobX + th, ty + th, withAlpha(TEXT, alpha));

            rowY += ROW_H;
        }
    }

    @Override
    public boolean mouseClicked(double mx, double my, int btn) {
        int sw = this.width;
        int sh = this.height;
        int totalW = SIDEBAR_W + GAP + PANEL_W;
        int x0 = (sw - totalW) / 2;
        int y0 = (sh - SIDEBAR_H) / 2;

        int rowY = y0 + HEADER_H + 2;
        for (Category cat : Category.values()) {
            if (isHover((int)mx, (int)my, x0, rowY, SIDEBAR_W, ROW_H)) {
                if (panelCategory != cat) {
                    panelCategory = cat;
                    panelProgress = 0f;
                }
                return true;
            }
            rowY += ROW_H;
        }

        if (panelCategory != null) {
            List<Module> mods = Voidwalker.moduleManager.getByCategory(panelCategory);
            int px = x0 + SIDEBAR_W + GAP;
            int py = y0 + HEADER_H;
            for (Module m : mods) {
                if (isHover((int)mx, (int)my, px, py, PANEL_W, ROW_H)) {
                    m.toggle();
                    return true;
                }
                py += ROW_H;
            }
        }

        return super.mouseClicked(mx, my, btn);
    }

    @Override
    public boolean isPauseScreen() { return false; }

    private static float approach(float cur, float target, float step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static boolean isHover(int mx, int my, int x, int y, int w, int h) {
        return mx >= x && mx <= x + w && my >= y && my <= y + h;
    }

    private static int withAlpha(int color, float alpha) {
        int a = (int)(((color >> 24) & 0xFF) * alpha);
        return (a << 24) | (color & 0x00FFFFFF);
    }
}
EOF

emit src/main/java/com/voidwalker/gui/Hud.java <<'EOF'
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
EOF

echo "  [gui] note: sans-serif requires a TTF at"
echo "  [gui]   src/main/resources/assets/minecraft/font/inter.ttf"
echo "  [gui]   (e.g. Inter-Regular.ttf renamed)."
echo "  [gui]   Without it, MC logs a warning and falls back to built-in."
echo "  [gui] done."
