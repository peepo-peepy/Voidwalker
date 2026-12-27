package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class AutoCrystal extends Module {
    private double range = 8.0;
    private int delayTicks = 2;
    private boolean silent = true;
    private double rotationSpeed = 0.6;
    private double jitter = 1.0;

    private int cooldown = 0;
    private float[] aimRot = null;
    private final Random random = new Random();

    public AutoCrystal() { super("AutoCrystal", "Detonates nearby crystals (silent rotation)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Range", 3.0, 12.0, 0.5, () -> range, v -> range = clamp(v, 3.0, 12.0)),
            new NumberSetting("Delay ticks", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10)),
            new BoolSetting("Silent rotations", () -> silent, v -> silent = v),
            new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)),
            new NumberSetting("Aim jitter", 0.0, 4.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0.0, 4.0))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (cooldown > 0) cooldown--;

        AABB box = mc.player.getBoundingBox().inflate(range);
        List<EndCrystal> crystals = mc.level.getEntitiesOfClass(EndCrystal.class, box);
        EndCrystal target = null;
        double best = Double.MAX_VALUE;
        for (EndCrystal c : crystals) {
            double d = c.distanceToSqr(mc.player);
            if (d < best) { best = d; target = c; }
        }
        if (target == null) { aimRot = null; return; }

        Vec3 point = target.getBoundingBox().getCenter();
        float[] desired = RotationUtil.toPoint(mc.player, point);

        if (silent) {
            float[] view = new float[]{ mc.player.getYRot(), mc.player.getXRot() };
            if (aimRot == null) aimRot = view;
            aimRot = RotationUtil.stepToward(aimRot, desired, (float) rotationSpeed);
            float jy = jitter > 0 ? RotationUtil.jitter(random, (float) jitter) : 0f;
            SilentRotations.set(RotationUtil.wrapDegrees(aimRot[0] + jy), aimRot[1]);
            if (Math.abs(RotationUtil.wrapDegrees(desired[0] - aimRot[0])) > 10f) return;
        } else {
            mc.player.setYRot(desired[0]);
            mc.player.setXRot(desired[1]);
        }

        if (cooldown > 0) return;
        mc.player.attack(target);
        cooldown = delayTicks;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.1f", range); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
