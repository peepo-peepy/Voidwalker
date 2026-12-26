package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ArmorItem;
import net.minecraft.world.item.ItemStack;

public class AutoArmor extends Module {
    public AutoArmor() { super("AutoArmor", "Equips best armor", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        for (int inv = 0; inv < mc.player.getInventory().items.size(); inv++) {
            ItemStack s = mc.player.getInventory().items.get(inv);
            if (!(s.getItem() instanceof ArmorItem ai)) continue;
            int targetSlot = switch (ai.getEquipmentSlot()) {
                case HEAD -> 5;
                case CHEST -> 6;
                case LEGS -> 7;
                case FEET -> 8;
                default -> -1;
            };
            if (targetSlot < 0) continue;
            ItemStack cur = mc.player.getInventory().armor.get(targetSlot - 5);
            if (cur.isEmpty() || s.getDamageValue() < cur.getDamageValue()) {
                int containerSlot = inv < 9 ? inv + 36 : inv;
                mc.gameMode.handleInventoryMouseClick(
                    mc.player.inventoryMenu.containerId,
                    containerSlot,
                    targetSlot,
                    ClickType.SWAP,
                    mc.player
                );
                return;
            }
        }
    }
    @Override public String getHudInfo() { return "auto"; }
}
