package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.world.entity.player.Player;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class Criticals extends Module {
    private double chance = 60.0;
    private double radius = 4.0;
    private boolean requireTarget = true;
    private int cooldown = 0;
    private final Random random = new Random();

    public Criticals() { super("Criticals", "Jump crits when a target is close (visible)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)),
            new NumberSetting("Radius", 2.0, 6.0, 0.5, () -> radius, v -> radius = clamp(v, 2.0, 6.0)),
            new BoolSetting("Require target", () -> requireTarget, v -> requireTarget = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (!mc.player.onGround()) return;
        if (requireTarget && !hasTarget()) return;
        if (random.nextDouble() * 100.0 > chance) return;

        mc.player.jumpFromGround();
        cooldown = 10;
    }

    private boolean hasTarget() {
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (p.distanceToSqr(mc.player) <= radius * radius) return true;
        }
        return false;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0f%%", chance); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
