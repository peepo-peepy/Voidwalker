package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.phys.EntityHitResult;

public class TriggerBot extends Module {
    public TriggerBot() { super("TriggerBot", "Auto-attacks when looking at entity", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.hitResult == null) return;
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive()) mc.player.attack(e);
        }
    }
}
