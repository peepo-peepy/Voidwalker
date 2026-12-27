package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.BowItem;
import net.minecraft.world.phys.Vec3;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class BowAimbot extends Module {
    private double range = 32.0;
    private double rotationSpeed = 0.6;
    private double jitter = 1.0;
    private boolean silent = true;

    private float[] aimRot = null;
    private final Random random = new Random();

    public BowAimbot() { super("BowAimbot", "Aims the bow at the nearest target", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Target range", 5, 64, 1, () -> range, v -> range = clamp(v, 5, 64)),
            new BoolSetting("Silent rotations", () -> silent, v -> silent = v),
            new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)),
            new NumberSetting("Aim jitter", 0.0, 4.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 4))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (!(mc.player.getUseItem().getItem() instanceof BowItem)) { aimRot = null; return; }

        Player best = null;
        double bestDist = Double.MAX_VALUE;
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            double d = p.distanceToSqr(mc.player);
            if (d < bestDist && d < range * range) { bestDist = d; best = p; }
        }
        if (best == null) { aimRot = null; return; }

        Vec3 point = best.getEyePosition().add(0, -0.1, 0);
        float[] desired = RotationUtil.toPoint(mc.player, point);

        if (silent) {
            float[] view = new float[]{ mc.player.getYRot(), mc.player.getXRot() };
            if (aimRot == null) aimRot = view;
            aimRot = RotationUtil.stepToward(aimRot, desired, (float) rotationSpeed);
            float jy = jitter > 0 ? RotationUtil.jitter(random, (float) jitter) : 0f;
            SilentRotations.set(RotationUtil.wrapDegrees(aimRot[0] + jy), aimRot[1]);
        } else {
            mc.player.setYRot(desired[0]);
            mc.player.setXRot(desired[1]);
        }
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0f", range); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
