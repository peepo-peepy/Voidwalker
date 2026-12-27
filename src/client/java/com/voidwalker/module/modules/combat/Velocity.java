package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class Velocity extends Module {
    private double horizontal = 15.0;
    private double vertical = 100.0;
    private double chance = 100.0;
    private boolean onlyOnGround = false;
    private final Random random = new Random();

    public Velocity() { super("Velocity", "Reduces knockback (client-side, silent)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Horizontal %", 0, 100, 5, () -> horizontal, v -> horizontal = clamp(v, 0, 100)),
            new NumberSetting("Vertical %", 0, 100, 5, () -> vertical, v -> vertical = clamp(v, 0, 100)),
            new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)),
            new BoolSetting("Only on ground", () -> onlyOnGround, v -> onlyOnGround = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.hurtTime <= 0) return;
        if (onlyOnGround && !mc.player.onGround()) return;
        if (random.nextDouble() * 100.0 > chance) return;

        var motion = mc.player.getDeltaMovement();
        mc.player.setDeltaMovement(
            motion.x * (horizontal / 100.0),
            motion.y * (vertical / 100.0),
            motion.z * (horizontal / 100.0)
        );
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0f%%", 100.0 - horizontal); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
