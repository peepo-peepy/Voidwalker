package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.core.component.DataComponents;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.equipment.Equippable;

import java.util.List;
import java.util.Random;

public class AutoArmor extends Module {
    private int delayTicks = 3;
    private boolean onlyWhenNoScreen = true;
    private int cooldown = 0;
    private final Random random = new Random();

    public AutoArmor() { super("AutoArmor", "Equips the best armor from the inventory", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Delay ticks", 1, 20, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 1, 20)),
            new BoolSetting("Only when no GUI", () -> onlyWhenNoScreen, v -> onlyWhenNoScreen = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (onlyWhenNoScreen && mc.screen != null) return;

        int size = mc.player.getInventory().getContainerSize();
        for (int inv = 0; inv < size; inv++) {
            ItemStack stack = mc.player.getInventory().getItem(inv);
            Equippable equippable = stack.get(DataComponents.EQUIPPABLE);
            if (equippable == null) continue;

            int targetSlot = switch (equippable.slot()) {
                case HEAD -> 5;
                case CHEST -> 6;
                case LEGS -> 7;
                case FEET -> 8;
                default -> -1;
            };
            if (targetSlot < 0) continue;

            ItemStack current = mc.player.getItemBySlot(equippable.slot());
            boolean better;
            if (current.isEmpty()) {
                better = true;
            } else {
                int newRemaining = stack.getMaxDamage() - stack.getDamageValue();
                int oldRemaining = current.getMaxDamage() - current.getDamageValue();
                better = stack.getMaxDamage() == 0 || newRemaining > oldRemaining + 5;
            }
            if (!better) continue;

            int containerSlot = inv < 9 ? inv + 36 : inv;
            mc.gameMode.handleInventoryMouseClick(
                mc.player.inventoryMenu.containerId,
                containerSlot,
                targetSlot,
                ClickType.SWAP,
                mc.player
            );
            cooldown = delayTicks + random.nextInt(delayTicks + 1);
            return;
        }
    }

    @Override public String getHudInfo() { return "auto"; }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
