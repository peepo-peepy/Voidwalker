package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.AABB;

public class KillAura extends Module {
    private double range = 4.5;
    public double getRange() { return range; }
    public void setRange(double value) { range = Math.max(2.0, Math.min(6.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Range", 2, 6, 0.5, () -> range, this::setRange));
    }
    public KillAura() { super("KillAura", "Attacks nearby players", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        AABB box = mc.player.getBoundingBox().inflate(range);
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (box.intersects(p.getBoundingBox())) {
                mc.player.attack(p);
                break;
            }
        }
    }
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.1f", range); }
}

