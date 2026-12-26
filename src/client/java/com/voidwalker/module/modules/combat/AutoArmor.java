package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.Equipable;
import net.minecraft.world.item.ItemStack;

public class AutoArmor extends Module {
    public AutoArmor() { super("AutoArmor", "Equips best armor", Category.COMBAT); }
    @Override public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        int size = mc.player.getInventory().getContainerSize();
        for (int inv = 0; inv < size; inv++) {
            ItemStack stack = mc.player.getInventory().getItem(inv);
            if (!(stack.getItem() instanceof Equipable equipable)) continue;
            int targetSlot = switch (equipable.getEquipmentSlot()) {
                case HEAD -> 5;
                case CHEST -> 6;
                case LEGS -> 7;
                case FEET -> 8;
                default -> -1;
            };
            if (targetSlot < 0) continue;
            ItemStack current = mc.player.getInventory().getArmor(targetSlot - 5);
            if (current.isEmpty() || stack.getDamageValue() < current.getDamageValue()) {
                int containerSlot = inv < 9 ? inv + 36 : inv;
                mc.gameMode.handleInventoryMouseClick(mc.player.inventoryMenu.containerId, containerSlot, targetSlot, ClickType.SWAP, mc.player);
                return;
            }
        }
    }
    @Override public String getHudInfo() { return "auto"; }
}
