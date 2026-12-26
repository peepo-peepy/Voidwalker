package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Velocity extends Module {
    public Velocity() { super("Velocity", "Reduces knockback", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.hurtTime > 0) {
            mc.player.setDeltaMovement(
                mc.player.getDeltaMovement().x * 0.2,
                mc.player.getDeltaMovement().y,
                mc.player.getDeltaMovement().z * 0.2
            );
        }
    }
    @Override public String getHudInfo() { return "80%"; }
}
