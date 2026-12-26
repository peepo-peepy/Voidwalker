package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;

public class AutoTotem extends Module {
    public AutoTotem() { super("AutoTotem", "Keeps a totem in offhand", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        ItemStack offhand = mc.player.getOffhandItem();
        if (offhand.is(Items.TOTEM_OF_UNDYING)) return;

        int foundSlot = -1;
        for (int i = 0; i < mc.player.getInventory().items.size(); i++) {
            if (mc.player.getInventory().items.get(i).is(Items.TOTEM_OF_UNDYING)) {
                foundSlot = i;
                break;
            }
        }
        if (foundSlot < 0) return;

        int containerSlot = foundSlot < 9 ? foundSlot + 36 : foundSlot;
        mc.gameMode.handleInventoryMouseClick(
            mc.player.inventoryMenu.containerId,
            containerSlot,
            40,
            ClickType.SWAP,
            mc.player
        );
    }
    @Override public String getHudInfo() { return "on"; }
}
