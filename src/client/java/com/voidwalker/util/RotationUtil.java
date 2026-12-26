package com.voidwalker.util;

import net.minecraft.world.entity.Entity;
import net.minecraft.world.phys.Vec3;

public class RotationUtil {
    public static float[] calcAngles(Vec3 from, Vec3 to) {
        double dx = to.x - from.x;
        double dy = to.y - from.y;
        double dz = to.z - from.z;
        double dist = Math.sqrt(dx * dx + dz * dz);
        float yaw = (float) (Math.toDegrees(Math.atan2(dz, dx)) - 90.0);
        float pitch = (float) -Math.toDegrees(Math.atan2(dy, dist));
        return new float[]{ yaw, pitch };
    }

    public static float[] toEntity(Entity viewer, Entity target) {
        Vec3 eye = viewer.getEyePosition();
        Vec3 tpos = target.position().add(0, target.getEyeHeight() / 2, 0);
        return calcAngles(eye, tpos);
    }

    public static void snapTo(Entity viewer, Entity target) {
        float[] a = toEntity(viewer, target);
        viewer.setYRot(a[0]);
        viewer.setXRot(a[1]);
    }
}
