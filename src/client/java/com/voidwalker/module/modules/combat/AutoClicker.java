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
import java.util.Locale;
import java.util.Random;

public class AutoClicker extends Module {
    private double cps = 10.0;
    private double jitter = 2.0;
    private boolean randomize = true;
    private boolean weaponOnly = true;
    private boolean requireTarget = true;

    private int cooldown = 0;
    private final Random random = new Random();

    public AutoClicker() { super("AutoClicker", "Clicks at a human-like CPS while on a target", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)),
            new NumberSetting("CPS jitter", 0, 5, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 5)),
            new BoolSetting("Randomize", () -> randomize, v -> randomize = v),
            new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v),
            new BoolSetting("Require target", () -> requireTarget, v -> requireTarget = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (cooldown > 0) { cooldown--; return; }

        if (weaponOnly) {
            var hand = mc.player.getMainHandItem();
            if (!hand.is(ItemTags.SWORDS) && !hand.is(ItemTags.AXES)) return;
        }

        Entity target = null;
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive() && e instanceof Player) target = e;
        }
        if (requireTarget && target == null) return;
        if (mc.player.getAttackStrengthScale(0.5f) < 0.9f) return;

        if (target != null) mc.player.attack(target);

        double effective = cps + (randomize ? (random.nextDouble() * 2.0 - 1.0) * jitter : 0.0);
        effective = clamp(effective, 1.0, 20.0);
        cooldown = Math.max(0, (int) Math.round(20.0 / effective) - 1);
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0fcps", cps); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
