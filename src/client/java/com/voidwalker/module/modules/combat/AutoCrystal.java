package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

import java.util.List;

public class AutoCrystal extends Module {
    private double range = 12.0;
    public double getRange() { return range; }
    public void setRange(double value) { range = Math.max(3.0, Math.min(12.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Range", 3, 12, 0.5, () -> range, this::setRange));
    }

    public AutoCrystal() { super("AutoCrystal", "Detonates nearby crystals", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        AABB box = mc.player.getBoundingBox().inflate(range);
        List<EndCrystal> crystals = mc.level.getEntitiesOfClass(EndCrystal.class, box);
        for (EndCrystal c : crystals) {
            Vec3 eye = mc.player.getEyePosition();
            double d = c.position().distanceTo(eye);
            if (d < range) {
                Vec3 delta = c.position().subtract(eye);
                float yaw = (float)(Math.toDegrees(Math.atan2(delta.z, delta.x)) - 90.0);
                float pitch = (float)(-Math.toDegrees(Math.atan2(delta.y,
                    Math.sqrt(delta.x * delta.x + delta.z * delta.z))));
                mc.player.setYRot(yaw);
                mc.player.setXRot(pitch);
                mc.player.attack(c);
                break;
            }
        }
    }
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.1f", range); }
}

