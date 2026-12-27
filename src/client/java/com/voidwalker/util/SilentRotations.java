package com.voidwalker.util;

public final class SilentRotations {
    private static float yaw = Float.NaN;
    private static float pitch = Float.NaN;
    private static float savedYaw;
    private static float savedPitch;
    private static boolean saved;

    private SilentRotations() {}

    public static void set(float y, float p) {
        yaw = y;
        pitch = p;
    }

    public static void clear() {
        yaw = Float.NaN;
        pitch = Float.NaN;
    }

    public static boolean isSet() {
        return !Float.isNaN(yaw) && !Float.isNaN(pitch);
    }

    public static float getYaw() { return yaw; }
    public static float getPitch() { return pitch; }

    public static void save(float y, float p) {
        savedYaw = y;
        savedPitch = p;
        saved = true;
    }

    public static float[] restore() {
        saved = false;
        return new float[]{ savedYaw, savedPitch };
    }

    public static boolean hasSaved() { return saved; }
}
