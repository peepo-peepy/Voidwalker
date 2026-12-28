package com.voidwalker.event;

public class Render3DEvent extends Event {
    private final float partialTick;
    public Render3DEvent(float partialTick) { this.partialTick = partialTick; }
    public float getPartialTick() { return partialTick; }
}
