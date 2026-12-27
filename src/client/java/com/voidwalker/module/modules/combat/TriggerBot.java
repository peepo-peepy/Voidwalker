package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.EntityHitResult;

import java.util.List;
import java.util.Random;

public class TriggerBot extends Module {
    private int delayTicks = 2;
    private double chance = 90.0;
    private double cps = 10.0;
    private boolean weaponOnly = false;
    private boolean playersOnly = true;

    private int reaction = 0;
    private int attackCooldown = 0;
    private Entity lastTarget = null;
    private final Random random = new Random();

    public TriggerBot() { super("TriggerBot", "Attacks the entity under the crosshair", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Reaction delay", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10)),
            new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)),
            new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)),
            new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v),
            new BoolSetting("Players only", () -> playersOnly, v -> playersOnly = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (attackCooldown > 0) attackCooldown--;

        if (!(mc.hitResult instanceof EntityHitResult ehr)) {
            lastTarget = null;
            reaction = 0;
            return;
        }
        Entity target = ehr.getEntity();
        if (target == mc.player || !target.isAlive()) { lastTarget = null; return; }
        if (playersOnly && !(target instanceof Player)) return;

        if (weaponOnly) {
            var hand = mc.player.getMainHandItem();
            if (!hand.is(ItemTags.SWORDS) && !hand.is(ItemTags.AXES)) return;
        }

        if (target != lastTarget) {
            lastTarget = target;
            reaction = delayTicks + (delayTicks > 0 ? random.nextInt(delayTicks + 1) : 0);
        }
        if (reaction > 0) { reaction--; return; }
        if (attackCooldown > 0) return;
        if (mc.player.getAttackStrengthScale(0.5f) < 0.9f) return;
        if (random.nextDouble() * 100.0 > chance) return;

        mc.player.attack(target);
        attackCooldown = Math.max(0, (int) Math.round(20.0 / cps) - 1);
    }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
