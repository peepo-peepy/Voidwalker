package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

import java.util.List;

public class AutoCrystal extends Module {
    public AutoCrystal() { super("AutoCrystal", "Detonates nearby crystals", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        AABB box = mc.player.getBoundingBox().inflate(12.0);
        List<EndCrystal> crystals = mc.level.getEntitiesOfClass(EndCrystal.class, box);
        for (EndCrystal c : crystals) {
            Vec3 eye = mc.player.getEyePosition();
            double d = c.position().distanceTo(eye);
            if (d < 12.0) {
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
    @Override public String getHudInfo() { return "12"; }
}
