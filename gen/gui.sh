#!/usr/bin/env bash
# gui domain — Fabric 1.21.11, sourced by gen/main.sh

echo "  [gui] generating ClickGUI + Hud + font..."

# ─────────────────────────────────────────────────────────
# Font: bundled in jar → loaded as a resource pack
# ─────────────────────────────────────────────────────────
emit src/main/resources/assets/voidwalker/font/default.json <<'EOF'
{
  "providers": [
    {
      "type": "ttf",
      "file": "voidwalker:inter.ttf",
      "size": 11.0,
      "oversample": 2.0
    },
    {
      "type": "reference",
      "id": "minecraft:include/unifont"
    }
  ]
}
EOF

TTF="src/main/resources/assets/voidwalker/font/inter.ttf"
if [ ! -f "$TTF" ]; then
    mkdir -p "$(dirname "$TTF")"
    echo "  [gui] fetching Inter variable TTF..."
    if curl -fsSL --retry 3 \
        "https://github.com/google/fonts/raw/main/ofl/inter/Inter%5Bopsz%2Cwght%5D.ttf" \
        -o "$TTF"; then
        echo "  [gui] wrote $TTF ($(wc -c < "$TTF") bytes)"
    else
        rm -f "$TTF"
        echo "  [gui] WARN: font fetch failed — vanilla font fallback"
    fi
else
    echo "  [gui] font present: $TTF"
fi

# ─────────────────────────────────────────────────────────
# ClickGUI — sidebar + panel, settings for Number/Bool/Mode
# ─────────────────────────────────────────────────────────
emit src/client/java/com/voidwalker/gui/ClickGUI.java <<'EOF'
package com.voidwalker.gui;

import com.voidwalker.VoidwalkerClient;
import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.ModeSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.input.MouseButtonEvent;
import net.minecraft.network.chat.Component;
import net.minecraft.network.chat.FontDescription;
import net.minecraft.resources.Identifier;

import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class ClickGUI extends Screen {
    private static final Identifier GUI_FONT = Identifier.fromNamespaceAndPath("voidwalker", "default");

    private static final int SIDEBAR_W = 100;
    private static final int SIDEBAR_H = 250;
    private static final int PANEL_W = 200;
    private static final int ROW_H = 16;
    private static final int SETTING_ROW_H = 32;
    private static final int HEADER_H = 22;
    private static final int PADDING = 6;
    private static final int GAP = 4;

    private static final int BG_SIDEBAR = 0xEE0E0E12;
    private static final int BG_PANEL = 0xEE14141A;
    private static final int BG_HEADER = 0xEE1A1A22;
    private static final int ACCENT = 0xFF00FF88;
    private static final int TEXT = 0xFFFFFFFF;
    private static final int TEXT_DIM = 0xFF888899;
    private static final int HOVER = 0x22FFFFFF;
    private static final int TRACK_OFF = 0xFF2A2A33;

    private Category panelCategory = null;
    private Module expandedModule = null;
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
        g.fill(0, 0, this.width, this.height, 0x80000000);

        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        openProgress = approach(openProgress, 1f, dt * 6f);

        int totalW = SIDEBAR_W + GAP + PANEL_W;
        int x0 = (this.width - totalW) / 2;
        int y0 = (this.height - SIDEBAR_H) / 2;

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
        drawText(g, "voidwalker", x + PADDING, y + 7, withAlpha(ACCENT, alpha));

        int rowY = y + HEADER_H + 2;
        for (Category cat : Category.values()) {
            boolean hover = isHover(mx, my, x, rowY, SIDEBAR_W, ROW_H);
            boolean active = cat == panelCategory;

            if (hover) g.fill(x + 2, rowY, x + SIDEBAR_W - 2, rowY + ROW_H, withAlpha(HOVER, alpha));
            if (active) g.fill(x + 2, rowY + 3, x + 4, rowY + ROW_H - 3, withAlpha(ACCENT, alpha));

            int color = active ? withAlpha(ACCENT, alpha)
                      : hover  ? withAlpha(TEXT, alpha)
                      :          withAlpha(TEXT_DIM, alpha);
            drawText(g, cat.display, x + PADDING + 4, rowY + 4, color);
            rowY += ROW_H;
        }
    }

    private void renderPanel(GuiGraphics g, int x, int y, int mx, int my, float dt, float alpha) {
        List<Module> mods = VoidwalkerClient.moduleManager.getByCategory(panelCategory);
        int panelH = HEADER_H + mods.size() * ROW_H + PADDING
                   + (mods.contains(expandedModule) ? settingsHeight(expandedModule) : 0);

        g.fill(x, y, x + PANEL_W, y + panelH, withAlpha(BG_PANEL, alpha));
        g.fill(x, y, x + PANEL_W, y + HEADER_H, withAlpha(BG_HEADER, alpha));
        drawText(g, panelCategory.display, x + PADDING, y + 7, withAlpha(TEXT, alpha));

        int rowY = y + HEADER_H;
        for (Module m : mods) {
            boolean hover = isHover(mx, my, x, rowY, PANEL_W, ROW_H);
            if (hover) g.fill(x, rowY, x + PANEL_W, rowY + ROW_H, withAlpha(HOVER, alpha));

            drawText(g, m.getName(), x + PADDING, rowY + 4,
                m.isEnabled() ? withAlpha(TEXT, alpha) : withAlpha(TEXT_DIM, alpha));

            float cur = toggleAnim.getOrDefault(m, m.isEnabled() ? 1f : 0f);
            float target = m.isEnabled() ? 1f : 0f;
            float next = approach(cur, target, dt * 10f);
            toggleAnim.put(m, next);

            int tw = 16, th = 8;
            int tx = x + PANEL_W - tw - PADDING;
            int ty = rowY + (ROW_H - th) / 2;

            g.fill(tx, ty, tx + tw, ty + th, withAlpha(TRACK_OFF, alpha));
            int fillW = (int)(tw * next);
            if (fillW > 0) g.fill(tx, ty, tx + fillW, ty + th, withAlpha(ACCENT, alpha));
            int knobX = tx + (int)((tw - th) * next);
            g.fill(knobX, ty, knobX + th, ty + th, withAlpha(TEXT, alpha));

            rowY += ROW_H;
            if (m == expandedModule && !m.getSettings().isEmpty()) {
                renderSettings(g, x, rowY, m, alpha);
                rowY += settingsHeight(m);
            }
        }
    }

    private int settingsHeight(Module module) {
        return module.getSettings().size() * SETTING_ROW_H;
    }

    private void renderSettings(GuiGraphics g, int x, int y, Module module, float alpha) {
        int index = 0;
        for (Setting setting : module.getSettings()) {
            int rowY = y + index * SETTING_ROW_H;
            g.fill(x + 3, rowY + 1, x + PANEL_W - 3, rowY + SETTING_ROW_H - 1,
                withAlpha(0xFF101018, alpha));
            drawText(g, setting.getName(), x + 8, rowY + 5, withAlpha(TEXT_DIM, alpha));

            if (setting instanceof NumberSetting number) {
                String value = number.getStep() < 1.0
                    ? String.format(Locale.ROOT, "%.1f", number.getValue())
                    : String.format(Locale.ROOT, "%.0f", number.getValue());
                drawText(g, value, x + PANEL_W - 34, rowY + 5, withAlpha(ACCENT, alpha));

                int sx = x + 8;
                int sw = PANEL_W - 16;
                int sy = rowY + 21;
                g.fill(sx, sy, sx + sw, sy + 4, withAlpha(TRACK_OFF, alpha));
                float progress = (float)((number.getValue() - number.getMin())
                    / (number.getMax() - number.getMin()));
                progress = Math.max(0f, Math.min(1f, progress));
                int fill = (int)(sw * progress);
                g.fill(sx, sy, sx + fill, sy + 4, withAlpha(ACCENT, alpha));
                int knobX = sx + fill - 3;
                g.fill(knobX, sy - 2, knobX + 6, sy + 6, withAlpha(TEXT, alpha));
            } else if (setting instanceof BoolSetting bool) {
                int tw = 16, th = 8;
                int tx = x + PANEL_W - tw - 10;
                int ty = rowY + (SETTING_ROW_H - th) / 2;
                g.fill(tx, ty, tx + tw, ty + th, withAlpha(TRACK_OFF, alpha));
                if (bool.getValue()) g.fill(tx, ty, tx + tw, ty + th, withAlpha(ACCENT, alpha));
                int knobX = tx + (bool.getValue() ? tw - th : 0);
                g.fill(knobX, ty, knobX + th, ty + th, withAlpha(TEXT, alpha));
            } else if (setting instanceof ModeSetting mode) {
                String label = mode.getMode();
                drawText(g, label, x + PANEL_W - 10 - label.length() * 5, rowY + 5,
                    withAlpha(ACCENT, alpha));
            }
            index++;
        }
    }

    private void handleClick(int mx, int my, int button) {
        int totalW = SIDEBAR_W + GAP + PANEL_W;
        int x0 = (this.width - totalW) / 2;
        int y0 = (this.height - SIDEBAR_H) / 2;

        int rowY = y0 + HEADER_H + 2;
        for (Category cat : Category.values()) {
            if (button == 0 && isHover(mx, my, x0, rowY, SIDEBAR_W, ROW_H)) {
                if (panelCategory != cat) {
                    panelCategory = cat;
                    expandedModule = null;
                    panelProgress = 0f;
                }
                return;
            }
            rowY += ROW_H;
        }

        if (panelCategory == null) return;

        List<Module> mods = VoidwalkerClient.moduleManager.getByCategory(panelCategory);
        int px = x0 + SIDEBAR_W + GAP;
        int py = y0 + HEADER_H;

        for (Module m : mods) {
            if (isHover(mx, my, px, py, PANEL_W, ROW_H)) {
                if (button == 1 && !m.getSettings().isEmpty()) {
                    expandedModule = expandedModule == m ? null : m;
                    return;
                }
                if (button == 0) {
                    m.toggle();
                    return;
                }
            }
            py += ROW_H;

            if (m == expandedModule && !m.getSettings().isEmpty()) {
                int settingIndex = 0;
                for (Setting setting : m.getSettings()) {
                    int settingY = py + settingIndex * SETTING_ROW_H;
                    if (setting instanceof NumberSetting number) {
                        int sliderX = px + 8;
                        int sliderW = PANEL_W - 16;
                        int sliderY = settingY + 21;
                        if (button == 0 && isHover(mx, my, sliderX, sliderY - 3, sliderW, 10)) {
                            double progress = Math.max(0.0, Math.min(1.0,
                                (mx - sliderX) / (double) sliderW));
                            number.setValue(number.getMin()
                                + progress * (number.getMax() - number.getMin()));
                            return;
                        }
                    } else if (button == 0
                            && isHover(mx, my, px + 3, settingY + 1, PANEL_W - 6, SETTING_ROW_H - 2)) {
                        if (setting instanceof BoolSetting bool) {
                            bool.toggle();
                            return;
                        }
                        if (setting instanceof ModeSetting mode) {
                            mode.cycle();
                            return;
                        }
                    }
                    settingIndex++;
                }
                py += settingsHeight(m);
            }
        }
    }

    @Override
    public boolean mouseClicked(MouseButtonEvent event, boolean doubled) {
        if (event.button() == 0 || event.button() == 1) {
            handleClick((int) event.x(), (int) event.y(), event.button());
            return true;
        }
        return super.mouseClicked(event, doubled);
    }

    @Override
    public boolean isPauseScreen() { return false; }

    private static void drawText(GuiGraphics g, String text, int x, int y, int color) {
        Component styled = Component.literal(text).withStyle(style ->
            style.withFont(new FontDescription.Resource(GUI_FONT)));
        g.drawString(Minecraft.getInstance().font, styled, x, y, color);
    }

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

# ─────────────────────────────────────────────────────────
# Hud — arraylist, sliding entrance, frame-independent
# ─────────────────────────────────────────────────────────
emit src/client/java/com/voidwalker/gui/Hud.java <<'EOF'
package com.voidwalker.gui;

import com.voidwalker.VoidwalkerClient;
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

    public void render(GuiGraphics g) {
        Minecraft mc = Minecraft.getInstance();
        if (mc.player == null || mc.options.hideGui) return;

        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        int sw = g.guiWidth();
        g.drawString(mc.font, "voidwalker", 4, 4, 0xFF00FF88);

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

echo "  [gui] done."
