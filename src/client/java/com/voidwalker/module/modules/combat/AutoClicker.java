package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.phys.EntityHitResult;

public class AutoClicker extends Module {
    private int cooldown = 0;
    private static final int DELAY_TICKS = 1;

    public AutoClicker() { super("AutoClicker", "Rapid left-click on target", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.hitResult == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive()) {
                mc.player.attack(e);
                cooldown = DELAY_TICKS;
            }
        }
    }
    @Override public String getHudInfo() { return "20cps"; }
}
