package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Velocity extends Module {
    private double horizontalPercent = 20.0;
    public double getHorizontalPercent() { return horizontalPercent; }
    public void setHorizontalPercent(double value) { horizontalPercent = Math.max(0, Math.min(100, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Horizontal %", 0, 100, 5, () -> horizontalPercent, this::setHorizontalPercent));
    }
    public Velocity() { super("Velocity", "Reduces knockback", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.hurtTime > 0) {
            mc.player.setDeltaMovement(
                mc.player.getDeltaMovement().x * (horizontalPercent / 100.0),
                mc.player.getDeltaMovement().y,
                mc.player.getDeltaMovement().z * (horizontalPercent / 100.0)
            );
        }
    }
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.0f%%", 100.0 - horizontalPercent); }
}

