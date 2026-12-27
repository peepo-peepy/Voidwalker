package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;

public class AutoWeapon extends Module {
    private double targetRange = 5.0;
    public double getTargetRange() { return targetRange; }
    public void setTargetRange(double value) { targetRange = Math.max(2.0, Math.min(8.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Target range", 2, 8, 0.5, () -> targetRange, this::setTargetRange));
    }

    public AutoWeapon() { super("AutoWeapon", "Switches to best weapon", Category.COMBAT); }
    @Override public void onTick() {
        if (mc.player == null || mc.level == null) return;
        boolean targetNear = false;
        for (Player player : mc.level.players()) {
            if (player != mc.player && player.isAlive() && player.distanceTo(mc.player) < targetRange) { targetNear = true; break; }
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

