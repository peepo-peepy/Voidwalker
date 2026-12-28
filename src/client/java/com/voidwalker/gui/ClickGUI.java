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
import org.lwjgl.glfw.GLFW;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Vape V4-style ClickGUI — "Central" layout.
 * Structure mirrors the recovered gg.vape.ui.click main frame:
 *   left category rail / search+profile header / module rows with
 *   animated switches / inline expanding settings / delayed tooltip.
 * Palette taken from the recovered ThemeColors table (accent rgb 6,161,126).
 */
public class ClickGUI extends Screen {
    // ── palette ──────────────────────────────────────────────
    private static final int ACCENT         = 0xFF06A17E;
    private static final int ACCENT_DARK    = 0xFF058669;
    private static final int BG             = 0xF2181718;
    private static final int SURFACE_HEADER = 0xFF252426;
    private static final int SURFACE_INSET  = 0xFF1F1E1F;
    private static final int SURFACE_BORDER = 0xFF2E2D2F;
    private static final int TEXT_PRIMARY   = 0xFFD1D1D1;
    private static final int TEXT_SECONDARY = 0xFFA3A3A3;
    private static final int TEXT_DIM       = 0xFF7A7A7A;

    // ── geometry ─────────────────────────────────────────────
    private static final int PANEL_W   = 432;
    private static final int PANEL_H   = 300;
    private static final int SIDEBAR_W = 96;
    private static final int HEADER_H  = 36;
    private static final int ROW_H     = 22;
    private static final int SETTING_H = 22;
    private static final int SLIDER_H  = 28;
    private static final int PAD       = 8;

    private static final boolean CUSTOM_FONT = false;
    private static final Identifier GUI_FONT = Identifier.fromNamespaceAndPath("voidwalker", "default");

    // ── state ────────────────────────────────────────────────
    private Category category = Category.COMBAT;
    private final Map<Module, Float> toggleAnim = new HashMap<>();
    private final Map<Module, Float> expandAnim = new HashMap<>();
    private Module expanded = null;

    private double scroll = 0;
    private double scrollTarget = 0;

    private NumberSetting sliderDrag = null;
    private int sliderTrackX = -1;
    private int sliderTrackW = 0;

    private Module hovered = null;
    private Module pendingHover = null;
    private long hoverStart = 0;

    private long lastFrame = System.nanoTime();
    private float openProgress = 0f;
    private float pageProgress = 0f;

    public ClickGUI() {
        super(Component.literal("Voidwalker"));
    }

    @Override
    protected void init() {
        super.init();
        lastFrame = System.nanoTime();
        openProgress = 0f;
        pageProgress = 0f;
        sliderDrag = null;
        hovered = null;
        pendingHover = null;
    }

    // ── geometry helpers ─────────────────────────────────────
    private int panelX() { return (this.width - PANEL_W) / 2; }
    private int panelY() { return Math.max(12, (this.height - PANEL_H) / 2 - 8); }
    private int listX()   { return panelX() + SIDEBAR_W + 2; }
    private int listY()   { return panelY() + HEADER_H; }
    private int listW()   { return PANEL_W - SIDEBAR_W - 3; }
    private int listH()   { return PANEL_H - HEADER_H - 8; }

    // ── render ───────────────────────────────────────────────
    @Override
    public void render(GuiGraphics g, int mouseX, int mouseY, float partial) {
        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        openProgress = approach(openProgress, 1f, dt * 6f);
        pageProgress = approach(pageProgress, 1f, dt * 12f);

        // backdrop — Vape dims + blurs; we dim.
        g.fill(0, 0, this.width, this.height, 0x99000000);

        int px = panelX();
        int py = panelY();

        // shadow
        roundRect(g, px - 3, py - 1, PANEL_W + 6, PANEL_H + 10, 12, 0x33000000);
        roundRect(g, px - 1, py + 1, PANEL_W + 2, PANEL_H + 4, 11, 0x40000000);

        // panel body + border
        bordered(g, px, py, PANEL_W, PANEL_H, 10, BG, SURFACE_BORDER);

        // sidebar (rounded left, square right)
        roundRect(g, px, py, SIDEBAR_W, PANEL_H, 10, SURFACE_HEADER);
        g.fill(px + SIDEBAR_W - 10, py, px + SIDEBAR_W, py + PANEL_H, SURFACE_HEADER);
        g.fill(px + SIDEBAR_W, py, px + SIDEBAR_W + 1, py + PANEL_H, SURFACE_BORDER);

        renderSidebar(g, px, py, mouseX, mouseY);
        renderMain(g, px, py, mouseX, mouseY, dt);
        renderTooltip(g, mouseX, mouseY);
        pollSlider(mouseX);

        super.render(g, mouseX, mouseY, partial);
    }

    private void renderSidebar(GuiGraphics g, int px, int py, int mx, int my) {
        drawText(g, "voidwalker", px + 12, py + 12, ACCENT, true);

        int y = py + 34;
        for (Category cat : Category.values()) {
            boolean active = cat == category;
            boolean hover = mx >= px + 4 && mx <= px + SIDEBAR_W - 4 && my >= y && my <= y + 22;

            if (active) {
                roundRect(g, px + 4, y, SIDEBAR_W - 8, 22, 4, 0x1A06A17E);
                roundRect(g, px + 4, y + 4, 2, 14, 1, ACCENT);
            } else if (hover) {
                roundRect(g, px + 4, y, SIDEBAR_W - 8, 22, 4, 0x18FFFFFF);
            }

            int color = active ? TEXT_PRIMARY : TEXT_SECONDARY;
            drawText(g, cat.display, px + 14, y + 7, color, active);
            y += 23;
        }

        drawText(g, "v1.0.0", px + 12, py + PANEL_H - 14, TEXT_DIM, false);
    }

    private void renderMain(GuiGraphics g, int px, int py, int mx, int my, float dt) {
        int x = px + SIDEBAR_W + 2;

        // header: search field + profile chip
        int searchW = PANEL_W - SIDEBAR_W - 2 - 64 - 20;
        roundRect(g, x + 10, py + 9, searchW, 18, 4, SURFACE_INSET);
        drawText(g, "Search...", x + 16, py + 14, TEXT_DIM, false);

        int chipW = 52;
        roundRect(g, x + PANEL_W - SIDEBAR_W - 2 - chipW - 10, py + 9, chipW, 18, 4, SURFACE_INSET);
        drawText(g, "default", x + PANEL_W - SIDEBAR_W - 2 - chipW, py + 14, TEXT_SECONDARY, false);

        // list
        int lx = listX(), ly = listY(), lw = listW(), lh = listH();
        List<Module> mods = new ArrayList<>(VoidwalkerClient.moduleManager.getByCategory(category));
        mods.sort(Comparator.comparing(Module::getName, String.CASE_INSENSITIVE_ORDER));

        double contentH = PAD;
        for (Module m : mods) contentH += ROW_H + extraHeight(m);
        contentH += PAD;
        scrollTarget = clamp(scrollTarget, 0, Math.max(0, contentH - lh));
        scroll = approach(scroll, scrollTarget, dt * 14f);

        pendingHover = null;

        g.enableScissor(lx, ly, lx + lw, ly + lh);
        double curY = ly + PAD - scroll;
        for (Module m : mods) {
            curY = drawModuleRow(g, m, lx, curY, lw, mx, my, dt);
        }
        g.disableScissor();

        if (pendingHover != hovered) {
            hovered = pendingHover;
            hoverStart = System.nanoTime();
        }

        // scrollbar
        if (contentH > lh) {
            int barX = lx + lw - 4;
            int barH = Math.max(16, (int) (lh * (lh / contentH)));
            int barY = ly + (int) ((lh - barH) * (scroll / Math.max(1.0, contentH - lh)));
            roundRect(g, barX, barY, 2, barH, 1, 0x66FFFFFF);
        }
    }

    private double drawModuleRow(GuiGraphics g, Module m, int x, double y, int w,
                                 int mx, int my, float dt) {
        boolean hover = mx >= x && mx <= x + w && my >= y && my <= y + ROW_H
                && my >= listY() && my <= listY() + listH();

        float ta = approach(toggleAnim.getOrDefault(m, m.isEnabled() ? 1f : 0f),
                m.isEnabled() ? 1f : 0f, dt * 12f);
        toggleAnim.put(m, ta);
        float ea = approach(expandAnim.getOrDefault(m, m == expanded ? 1f : 0f),
                m == expanded ? 1f : 0f, dt * 14f);
        expandAnim.put(m, ea);

        if (hover) pendingHover = m;

        if (hover) roundRect(g, x + 4, (int) y, w - 8, ROW_H - 2, 4, 0x14FFFFFF);

        drawText(g, m == expanded ? "v" : ">", x + 8, (int) y + 7, TEXT_DIM, false);
        drawText(g, m.getName(), x + 18, (int) y + 7,
                m.isEnabled() ? TEXT_PRIMARY : TEXT_SECONDARY, m.isEnabled());
        drawSwitch(g, x + w - 30, (int) y + 7, ta);

        double nextY = y + ROW_H;

        if (ea > 0.01f) {
            double total = settingsHeight(m);
            int shown = (int) (total * ea);
            if (shown > 1) {
                int sx = x + 12, sw = w - 12;
                g.enableScissor(x, (int) nextY, x + w, (int) nextY + shown);
                int sy = (int) nextY;
                for (Setting s : m.getSettings()) {
                    sy = drawSetting(g, s, sx, sy, sw, mx, my, ea);
                }
                g.disableScissor();
            }
            nextY += total * ea;
        }
        return nextY;
    }

    private int drawSetting(GuiGraphics g, Setting s, int x, int y, int w,
                            int mx, int my, float alpha) {
        boolean number = s instanceof NumberSetting;
        int h = number ? SLIDER_H : SETTING_H;
        boolean hover = mx >= x && mx <= x + w && my >= y && my <= y + h - 2;

        if (hover) roundRect(g, x, y, w, h - 2, 4, 0x10FFFFFF);

        if (s instanceof NumberSetting ns) {
            String val = ns.getStep() < 1.0
                    ? String.format(Locale.ROOT, "%.1f", ns.getValue())
                    : String.format(Locale.ROOT, "%.0f", ns.getValue());
            drawText(g, ns.getName(), x + 4, y + 4, TEXT_SECONDARY, false);
            drawText(g, val, x + w - 4 - this.font.width(val), y + 4, ACCENT, false);

            int tx = x + 4, tw = w - 8, ty = y + 19;
            roundRect(g, tx, ty, tw, 3, 1, 0xFF2A292B);
            double p = (ns.getValue() - ns.getMin()) / Math.max(1e-9, ns.getMax() - ns.getMin());
            p = clamp(p, 0, 1);
            int fill = (int) (tw * p);
            if (fill > 0) roundRect(g, tx, ty, fill, 3, 1, ACCENT);
            int knobX = tx + fill - 3;
            roundRect(g, knobX, ty - 2, 6, 7, 3, TEXT_PRIMARY);
        } else if (s instanceof BoolSetting bs) {
            drawText(g, bs.getName(), x + 4, y + 6, TEXT_SECONDARY, false);
            drawSwitch(g, x + w - 30, y + 6, bs.getValue() ? 1f : 0f);
        } else if (s instanceof ModeSetting ms) {
            drawText(g, ms.getName(), x + 4, y + 6, TEXT_SECONDARY, false);
            String val = ms.getMode();
            drawText(g, val, x + w - 4 - this.font.width(val), y + 6, ACCENT, false);
        }
        return y + h;
    }

    private void drawSwitch(GuiGraphics g, int x, int y, float t) {
        roundRect(g, x, y, 22, 10, 5, 0xFF2A292B);
        int knobX = x + 1 + (int) Math.round(12 * clamp(t, 0, 1));
        int knob = t > 0.5f ? ACCENT : TEXT_SECONDARY;
        roundRect(g, knobX, y + 1, 8, 8, 4, knob);
    }

    private int settingsHeight(Module m) {
        int total = 0;
        for (Setting s : m.getSettings()) total += (s instanceof NumberSetting) ? SLIDER_H : SETTING_H;
        return total;
    }

    private double extraHeight(Module m) {
        float ea = expandAnim.getOrDefault(m, m == expanded ? 1f : 0f);
        return settingsHeight(m) * ea;
    }

    // ── tooltip (delayed, Vape-style) ────────────────────────
    private void renderTooltip(GuiGraphics g, int mx, int my) {
        if (hovered == null) return;
        if (System.nanoTime() - hoverStart < 800_000_000L) return;
        String desc = hovered.getDescription();
        if (desc == null || desc.isEmpty()) return;

        List<String> lines = wrap(desc, 150);
        int w = 0;
        for (String l : lines) w = Math.max(w, this.font.width(l));
        w += 12;
        int h = lines.size() * 10 + 10;
        int tx = Math.min(mx + 12, this.width - w - 4);
        int ty = Math.min(my + 12, this.height - h - 4);

        bordered(g, tx, ty, w, h, 5, 0xF21F1E1F, SURFACE_BORDER);
        int ly = ty + 6;
        for (String l : lines) {
            drawText(g, l, tx + 6, ly, TEXT_PRIMARY, false);
            ly += 10;
        }
    }

    private List<String> wrap(String text, int maxWidth) {
        List<String> out = new ArrayList<>();
        StringBuilder cur = new StringBuilder();
        for (String word : text.split(" ")) {
            String test = cur.length() == 0 ? word : cur + " " + word;
            if (this.font.width(test) > maxWidth && cur.length() > 0) {
                out.add(cur.toString());
                cur = new StringBuilder(word);
            } else {
                cur = new StringBuilder(test);
            }
        }
        if (cur.length() > 0) out.add(cur.toString());
        return out;
    }

    // ── input ────────────────────────────────────────────────
    @Override
    public boolean mouseClicked(MouseButtonEvent event, boolean doubled) {
        handleClick((int) event.x(), (int) event.y(), event.button());
        return true;
    }

    private void handleClick(int mx, int my, int button) {
        int px = panelX(), py = panelY();
        if (mx < px || mx > px + PANEL_W || my < py || my > py + PANEL_H) return;

        // sidebar
        if (mx <= px + SIDEBAR_W) {
            int y = py + 34;
            for (Category cat : Category.values()) {
                if (my >= y && my <= y + 22) {
                    if (category != cat) {
                        category = cat;
                        pageProgress = 0f;
                        scroll = 0;
                        scrollTarget = 0;
                        expanded = null;
                    }
                    return;
                }
                y += 23;
            }
            return;
        }

        // list
        int lx = listX(), ly = listY(), lw = listW(), lh = listH();
        if (mx < lx || mx > lx + lw || my < ly || my > ly + lh) return;

        List<Module> mods = new ArrayList<>(VoidwalkerClient.moduleManager.getByCategory(category));
        mods.sort(Comparator.comparing(Module::getName, String.CASE_INSENSITIVE_ORDER));

        double curY = ly + PAD - scroll;
        for (Module m : mods) {
            if (my >= curY && my <= curY + ROW_H) {
                boolean chevron = mx < lx + 16;
                if (chevron || button == 1) {
                    expanded = (expanded == m) ? null : m;
                } else if (button == 0) {
                    m.toggle();
                }
                return;
            }
            curY += ROW_H;

            if (m == expanded || expandAnim.getOrDefault(m, 0f) > 0.01f) {
                int sx = lx + 12, sw = lw - 12;
                int sy = (int) curY;
                for (Setting s : m.getSettings()) {
                    int h = (s instanceof NumberSetting) ? SLIDER_H : SETTING_H;
                    if (my >= sy && my <= sy + h - 2) {
                        if (s instanceof NumberSetting ns && button == 0) {
                            int tx = sx + 4, tw = sw - 8;
                            double p = clamp((mx - tx) / (double) tw, 0, 1);
                            ns.setValue(ns.getMin() + p * (ns.getMax() - ns.getMin()));
                            sliderDrag = ns;
                            sliderTrackX = tx;
                            sliderTrackW = tw;
                        } else if (s instanceof BoolSetting bs && button == 0) {
                            bs.toggle();
                        } else if (s instanceof ModeSetting ms && button == 0) {
                            ms.cycle();
                        }
                        return;
                    }
                    sy += h;
                }
                curY += settingsHeight(m) * expandAnim.getOrDefault(m, 0f);
            }
        }
    }

    private void pollSlider(int mouseX) {
        if (sliderDrag == null) return;
        long windowHandle = Minecraft.getInstance()
                .getWindow()
                .handle();
        boolean down = GLFW.glfwGetMouseButton(windowHandle, GLFW.GLFW_MOUSE_BUTTON_LEFT) == GLFW.GLFW_PRESS;
        if (down && sliderTrackW > 0) {
            double p = clamp((mouseX - sliderTrackX) / (double) sliderTrackW, 0, 1);
            sliderDrag.setValue(sliderDrag.getMin() + p * (sliderDrag.getMax() - sliderDrag.getMin()));
        } else {
            sliderDrag = null;
            sliderTrackX = -1;
            sliderTrackW = 0;
        }
    }

    @Override
    public boolean mouseScrolled(double mouseX, double mouseY, double scrollX, double scrollY) {
        int lx = listX(), ly = listY(), lw = listW(), lh = listH();
        if (mouseX >= lx && mouseX <= lx + lw && mouseY >= ly && mouseY <= ly + lh) {
            scrollTarget -= scrollY * 24;
            return true;
        }
        return false;
    }

    @Override
    public boolean isPauseScreen() { return false; }

    // ── drawing helpers ──────────────────────────────────────
    private void drawText(GuiGraphics g, String text, int x, int y, int color, boolean shadow) {
        if (CUSTOM_FONT) {
            Component styled = Component.literal(text).withStyle(style ->
                style.withFont(new FontDescription.Resource(GUI_FONT)));
            g.drawString(this.font, styled, x, y, color, shadow);
        } else {
            g.drawString(this.font, text, x, y, color, shadow);
        }
    }

    private static void roundRect(GuiGraphics g, int x, int y, int w, int h, int r, int color) {
        if (w <= 0 || h <= 0) return;
        r = Math.min(r, Math.min(w, h) / 2);
        if (r <= 0) { g.fill(x, y, x + w, y + h, color); return; }
        for (int i = 0; i < r; i++) {
            double dy = r - i - 0.5;
            int inset = (int) Math.round(r - Math.sqrt(Math.max(0, r * r - dy * dy)));
            g.fill(x + inset, y + i, x + w - inset, y + i + 1, color);
            g.fill(x + inset, y + h - i - 1, x + w - inset, y + h - i, color);
        }
        g.fill(x, y + r, x + w, y + h - r, color);
    }

    private static void bordered(GuiGraphics g, int x, int y, int w, int h, int r, int fill, int border) {
        roundRect(g, x, y, w, h, r, border);
        roundRect(g, x + 1, y + 1, w - 2, h - 2, Math.max(0, r - 1), fill);
    }

    private static float approach(float cur, float target, float step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static double approach(double cur, double target, double step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static double clamp(double v, double min, double max) {
        return Math.max(min, Math.min(max, v));
    }
}
