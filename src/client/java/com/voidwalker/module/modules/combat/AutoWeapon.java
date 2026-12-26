package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;

public class AutoWeapon extends Module {
    public AutoWeapon() { super("AutoWeapon", "Switches to best weapon", Category.COMBAT); }
    @Override public void onTick() {
        if (mc.player == null || mc.level == null) return;
        boolean targetNear = false;
        for (Player player : mc.level.players()) {
            if (player != mc.player && player.isAlive() && player.distanceTo(mc.player) < 5.0) { targetNear = true; break; }
        }
        if (!targetNear) return;
        int bestSlot = -1;
        for (int i = 0; i < 9; i++) {
            ItemStack stack = mc.player.getInventory().getItem(i);
            if (stack.is(ItemTags.SWORDS)) { bestSlot = i; break; }
        }
        if (bestSlot >= 0 && mc.player.getInventory().getSelectedSlot() != bestSlot) {
            mc.player.getInventory().setSelectedSlot(bestSlot);
        }
    }
    @Override public String getHudInfo() { return "melee"; }
}
