package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Criticals extends Module {
    public Criticals() { super("Criticals", "Always critical hits", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.onGround() && mc.player.getDeltaMovement().y == 0) {
            mc.player.jumpFromGround();
        }
    }
}
