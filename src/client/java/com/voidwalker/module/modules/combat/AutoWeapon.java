package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;

import java.util.List;
import java.util.Random;

public class AutoWeapon extends Module {
    private double targetRange = 5.0;
    private int delayTicks = 2;
    private int cooldown = 0;
    private final Random random = new Random();

    public AutoWeapon() { super("AutoWeapon", "Switches to the best melee weapon in the hotbar", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Target range", 2.0, 8.0, 0.5, () -> targetRange, v -> targetRange = clamp(v, 2.0, 8.0)),
            new NumberSetting("Delay ticks", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (cooldown > 0) { cooldown--; return; }

        boolean targetNear = false;
        for (Player player : mc.level.players()) {
            if (player != mc.player && player.isAlive()
                    && player.distanceToSqr(mc.player) <= targetRange * targetRange) {
                targetNear = true;
                break;
            }
        }
        if (!targetNear) return;

        var hand = mc.player.getMainHandItem();
        if (hand.is(ItemTags.SWORDS) || hand.is(ItemTags.AXES)) return;

        int bestSlot = -1;
        for (int i = 0; i < 9; i++) {
            ItemStack stack = mc.player.getInventory().getItem(i);
            if (stack.is(ItemTags.SWORDS)) { bestSlot = i; break; }
        }
        if (bestSlot < 0) {
            for (int i = 0; i < 9; i++) {
                ItemStack stack = mc.player.getInventory().getItem(i);
                if (stack.is(ItemTags.AXES)) { bestSlot = i; break; }
            }
        }
        if (bestSlot >= 0 && mc.player.getInventory().getSelectedSlot() != bestSlot) {
            mc.player.getInventory().setSelectedSlot(bestSlot);
            cooldown = delayTicks + random.nextInt(delayTicks + 1);
        }
    }

    @Override public String getHudInfo() { return "melee"; }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
