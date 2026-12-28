package com.voidwalker.event;

import net.minecraft.network.protocol.Packet;

public class PacketEvent extends Event {
    private final Packet<?> packet;
    public PacketEvent(Packet<?> packet) { this.packet = packet; }
    public Packet<?> getPacket() { return packet; }
}
