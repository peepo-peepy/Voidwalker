package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.AxeItem;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.SwordItem;

public class AutoWeapon extends Module {
    public AutoWeapon() { super("AutoWeapon", "Switches to best weapon", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        boolean targetNear = false;
        for (Player p : mc.level.players()) {
            if (p != mc.player && p.isAlive() && p.distanceTo(mc.player) < 5.0) {
                targetNear = true; break;
            }
        }
        if (!targetNear) return;

        int bestSlot = -1;
        int bestScore = 0;
        for (int i = 0; i < 9; i++) {
            ItemStack s = mc.player.getInventory().items.get(i);
            int score = 0;
            if (s.getItem() instanceof SwordItem sw) score = (int) sw.getDamage();
            else if (s.getItem() instanceof AxeItem ax) score = (int) ax.getDamage() - 1;
            if (score > bestScore) { bestScore = score; bestSlot = i; }
        }
        if (bestSlot >= 0 && mc.player.getInventory().selected != bestSlot) {
            mc.player.getInventory().selected = bestSlot;
        }
    }
    @Override public String getHudInfo() { return "melee"; }
}
