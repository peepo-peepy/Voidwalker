package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.util.RotationUtil;
import net.minecraft.world.entity.player.Player;

public class BowAimbot extends Module {
    private double range = 40.0;
    public double getRange() { return range; }
    public void setRange(double value) { range = Math.max(5.0, Math.min(64.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Target range", 5, 64, 1, () -> range, this::setRange));
    }

    public BowAimbot() { super("BowAimbot", "Aims bow at nearest target", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (!mc.player.isUsingItem()) return;

        Player best = null;
        double bestDist = Double.MAX_VALUE;
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            double d = p.distanceTo(mc.player);
            if (d < bestDist && d < range) { bestDist = d; best = p; }
        }
        if (best == null) return;
        float[] a = RotationUtil.toEntity(mc.player, best);
        mc.player.setYRot(a[0]);
        mc.player.setXRot(a[1]);
    }
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.0f", range); }
}

