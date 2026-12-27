package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class KillAura extends Module {
    private double range = 4.2;
    private double cps = 8.0;
    private double hitChance = 85.0;
    private boolean silent = true;
    private boolean visibleCheck = true;
    private boolean weaponOnly = true;
    private double rotationSpeed = 0.55;
    private double jitter = 1.5;

    private int attackCooldown = 0;
    private float[] aimRot = null;
    private final Random random = new Random();

    public KillAura() { super("KillAura", "Attacks nearby players (silent rotations)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Range", 2.0, 6.0, 0.1, () -> range, v -> range = clamp(v, 2.0, 6.0)),
            new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)),
            new NumberSetting("Hit chance %", 0, 100, 5, () -> hitChance, v -> hitChance = clamp(v, 0, 100)),
            new BoolSetting("Silent rotations", () -> silent, v -> silent = v),
            new BoolSetting("Visible check", () -> visibleCheck, v -> visibleCheck = v),
            new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v),
            new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)),
            new NumberSetting("Aim jitter", 0.0, 5.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 5))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (attackCooldown > 0) attackCooldown--;

        if (weaponOnly) {
            var hand = mc.player.getMainHandItem();
            if (!hand.is(ItemTags.SWORDS) && !hand.is(ItemTags.AXES)) {
                aimRot = null;
                return;
            }
        }

        Player target = findTarget();
        if (target == null) { aimRot = null; return; }

        Vec3 point = target.position().add(0, target.getEyeHeight() * 0.85, 0);
        float[] desired = RotationUtil.toPoint(mc.player, point);

        if (silent) {
            float[] view = new float[]{ mc.player.getYRot(), mc.player.getXRot() };
            if (aimRot == null) aimRot = view;
            aimRot = RotationUtil.stepToward(aimRot, desired, (float) rotationSpeed);
            float jy = jitter > 0 ? RotationUtil.jitter(random, (float) jitter) : 0f;
            float jp = jitter > 0 ? RotationUtil.jitter(random, (float) jitter * 0.5f) : 0f;
            SilentRotations.set(RotationUtil.wrapDegrees(aimRot[0] + jy), aimRot[1] + jp);

            if (Math.abs(RotationUtil.wrapDegrees(desired[0] - aimRot[0])) > 8f) return;
        } else {
            mc.player.setYRot(desired[0]);
            mc.player.setXRot(desired[1]);
        }

        if (mc.player.getAttackStrengthScale(0.5f) < 0.95f) return;
        if (attackCooldown > 0) return;
        if (random.nextDouble() * 100.0 > hitChance) return;

        mc.player.attack(target);
        attackCooldown = Math.max(0, (int) Math.round(20.0 / cps) - 1);
    }

    private Player findTarget() {
        AABB box = mc.player.getBoundingBox().inflate(range, range * 0.5, range);
        Player best = null;
        double bestDist = Double.MAX_VALUE;
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (!box.intersects(p.getBoundingBox())) continue;
            double d = p.distanceToSqr(mc.player);
            if (d >= bestDist) continue;
            if (visibleCheck && !RotationUtil.hasLineOfSight(mc.player, p.getEyePosition())) continue;
            bestDist = d;
            best = p;
        }
        return best;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.1f", range); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
