package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.phys.EntityHitResult;

public class AutoClicker extends Module {
    private int cooldown = 0;
    private int cps = 20;

    public int getCps() { return cps; }
    public void setCps(double value) { cps = (int)Math.round(Math.max(1, Math.min(20, value))); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("CPS", 1, 20, 1, () -> cps, this::setCps));
    }

    public AutoClicker() { super("AutoClicker", "Rapid left-click on target", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.hitResult == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive()) {
                mc.player.attack(e);
                cooldown = Math.max(0, (int)Math.round(20.0 / cps) - 1);
            }
        }
    }
    @Override public String getHudInfo() { return cps + "cps"; }
}

