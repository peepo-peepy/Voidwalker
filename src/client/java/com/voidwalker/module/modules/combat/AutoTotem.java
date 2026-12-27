package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.Items;

import java.util.List;
import java.util.Random;

public class AutoTotem extends Module {
    private int minDelay = 3;
    private int maxDelay = 8;
    private boolean onlyWhenNoScreen = true;
    private boolean requireDamage = false;

    private int cooldown = 0;
    private final Random random = new Random();

    public AutoTotem() { super("AutoTotem", "Keeps a totem in the offhand", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Min delay", 1, 10, 1, () -> minDelay, v -> minDelay = (int) clamp(v, 1, 20)),
            new NumberSetting("Max delay", 1, 20, 1, () -> maxDelay, v -> maxDelay = (int) clamp(v, minDelay, 40)),
            new BoolSetting("Only when no GUI", () -> onlyWhenNoScreen, v -> onlyWhenNoScreen = v),
            new BoolSetting("Only when hurt", () -> requireDamage, v -> requireDamage = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (onlyWhenNoScreen && mc.screen != null) return;
        if (mc.player.getOffhandItem().is(Items.TOTEM_OF_UNDYING)) return;
        if (requireDamage && mc.player.getHealth() > 10.0f) return;

        int size = mc.player.getInventory().getContainerSize();
        int found = -1;
        for (int i = 0; i < size; i++) {
            if (mc.player.getInventory().getItem(i).is(Items.TOTEM_OF_UNDYING)) { found = i; break; }
        }
        if (found < 0) return;

        int containerSlot = found < 9 ? found + 36 : found;
        mc.gameMode.handleInventoryMouseClick(
            mc.player.inventoryMenu.containerId,
            containerSlot,
            40,
            ClickType.SWAP,
            mc.player
        );
        cooldown = minDelay + random.nextInt(Math.max(1, maxDelay - minDelay + 1));
    }

    @Override public String getHudInfo() { return "on"; }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
