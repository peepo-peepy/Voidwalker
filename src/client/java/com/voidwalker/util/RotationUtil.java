package com.voidwalker.util;

import net.minecraft.world.entity.Entity;
import net.minecraft.world.level.ClipContext;
import net.minecraft.world.phys.BlockHitResult;
import net.minecraft.world.phys.HitResult;
import net.minecraft.world.phys.Vec3;

import java.util.Random;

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

    public static float[] toPoint(Entity viewer, Vec3 point) {
        return calcAngles(viewer.getEyePosition(), point);
    }

    public static void snapTo(Entity viewer, Entity target) {
        float[] a = toEntity(viewer, target);
        viewer.setYRot(a[0]);
        viewer.setXRot(a[1]);
    }

    public static boolean hasLineOfSight(Entity viewer, Vec3 target) {
        Vec3 eye = viewer.getEyePosition();
        BlockHitResult hit = viewer.level().clip(new ClipContext(
            eye, target, ClipContext.Block.COLLIDER, ClipContext.Fluid.NONE, viewer));
        return hit.getType() == HitResult.Type.MISS;
    }

    public static float wrapDegrees(float angle) {
        angle %= 360.0f;
        if (angle >= 180.0f) angle -= 360.0f;
        if (angle < -180.0f) angle += 360.0f;
        return angle;
    }

    public static float[] stepToward(float[] current, float[] target, float speed) {
        float yawDelta = wrapDegrees(target[0] - current[0]);
        float pitchDelta = target[1] - current[1];
        float yaw = wrapDegrees(current[0] + yawDelta * speed);
        float pitch = current[1] + pitchDelta * speed;
        pitch = Math.max(-90.0f, Math.min(90.0f, pitch));
        return new float[]{ yaw, pitch };
    }

    public static float jitter(Random random, float amount) {
        return (random.nextFloat() * 2.0f - 1.0f) * amount;
    }
}
