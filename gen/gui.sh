#!/usr/bin/env bash
# gui domain — ClickGUI + Hud, sourced by gen/main.sh

echo "  [gui] generating ClickGUI + Hud..."

emit src/main/java/com/voidwalker/gui/ClickGUI.java <<'EOF'
package com.voidwalker.gui;

import com.voidwalker.Voidwalker;
import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.network.chat.Component;

import java.util.List;

public class ClickGUI extends Screen {
    private static final int PANEL_W = 130;
    private static final int GAP = 8;

    public ClickGUI() {
        super(Component.literal("Voidwalker"));
    }

    @Override
    public void render(GuiGraphics g, int mouseX, int mouseY, float partial) {
        this.renderBackground(g);
        int x = 20;
        for (Category cat : Category.values()) {
            g.fill(x, 20, x + PANEL_W, 20 + 22, 0xAA1A1A2E);
            g.drawString(this.font, cat.display, x + 6, 28, 0xFFFFFFFF);
            int y = 20 + 22;
            List<Module> mods = Voidwalker.moduleManager.getByCategory(cat);
            for (Module m : mods) {
                int c = m.isEnabled() ? 0xFF00FF88 : 0xFF666666;
                g.drawString(this.font, m.getName(), x + 6, y + 4, c);
                y += 16;
            }
            x += PANEL_W + GAP;
        }
        super.render(g, mouseX, mouseY, partial);
    }

    @Override
    public boolean mouseClicked(double mx, double my, int btn) {
        int x = 20;
        for (Category cat : Category.values()) {
            int y = 20 + 22;
            for (Module m : Voidwalker.moduleManager.getByCategory(cat)) {
                if (mx >= x && mx <= x + PANEL_W && my >= y && my <= y + 16) {
                    m.toggle();
                    return true;
                }
                y += 16;
            }
            x += PANEL_W + GAP;
        }
        return super.mouseClicked(mx, my, btn);
    }

    @Override
    public boolean isPauseScreen() { return false; }
}
EOF

emit src/main/java/com/voidwalker/gui/Hud.java <<'EOF'
package com.voidwalker.gui;

import com.voidwalker.Voidwalker;
import com.voidwalker.module.Module;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

public class Hud {
    public void render(GuiGraphics g, float partialTick) {
        Minecraft mc = Minecraft.getInstance();
        if (mc.player == null || mc.options.hideGui) return;

        g.drawString(mc.font, "voidwalker 1.0", 4, 4, 0xFF00FF88);

        List<Module> active = new ArrayList<>();
        for (Module m : Voidwalker.moduleManager.getModules())
            if (m.isEnabled()) active.add(m);
        active.sort(Comparator.comparingInt(m -> -mc.font.width(m.getName())));
        int y = 4;
        for (Module m : active) {
            String info = m.getHudInfo();
            String line = info.isEmpty() ? m.getName() : m.getName() + " " + info;
            int w = mc.font.width(line);
            g.drawString(mc.font, line, g.guiWidth() - w - 4, y, 0xFF00FF88);
            y += 10;
        }
    }
}
EOF

echo "  [gui] done."
