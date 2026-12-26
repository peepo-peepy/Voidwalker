package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.AABB;

public class KillAura extends Module {
    public KillAura() { super("KillAura", "Attacks nearby players", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        double range = 4.5;
        AABB box = mc.player.getBoundingBox().inflate(range);
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (box.intersects(p.getBoundingBox())) {
                mc.player.attack(p);
                break;
            }
        }
    }
    @Override public String getHudInfo() { return "4.5"; }
}
