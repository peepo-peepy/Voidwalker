package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.Vec3;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

public class Backtrack extends Module {
    private final Map<UUID, Deque<Vec3>> history = new HashMap<>();
    private int maxTicks = 12;
    private double maxDistance = 32.0;

    public Backtrack() { super("Backtrack", "Position history for lag shots", Category.COMBAT); }

    @Override protected void onEnable() {
        add(new NumberSetting("History ticks", 1, 40, 1, () -> maxTicks, v -> maxTicks = (int) clamp(v, 1, 40)));
        add(new NumberSetting("Max distance", 8, 64, 4, () -> maxDistance, v -> maxDistance = clamp(v, 8, 64)));
    }

    @Override public void onTick() {
        if (mc.level == null || mc.player == null) return;
        double maxSqr = maxDistance * maxDistance;
        for (Player p : mc.level.players()) {
            if (p == mc.player) continue;
            if (p.distanceToSqr(mc.player) > maxSqr) continue;
            Deque<Vec3> q = history.computeIfAbsent(p.getUUID(), k -> new ArrayDeque<>());
            q.addLast(p.position());
            while (q.size() > maxTicks) q.removeFirst();
        }
    }

    public Vec3 delayedPosition(Player p) {
        Deque<Vec3> q = history.get(p.getUUID());
        if (q == null || q.isEmpty()) return p.position();
        return q.peekFirst();
    }

    @Override public String getHudInfo() { return "" + maxTicks; }
    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
