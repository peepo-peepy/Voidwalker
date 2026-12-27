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
    public int getMaxTicks() { return maxTicks; }
    public void setMaxTicks(double value) { maxTicks = (int)Math.round(Math.max(1, Math.min(40, value))); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("History ticks", 1, 40, 1, () -> maxTicks, this::setMaxTicks));
    }

    public Backtrack() { super("Backtrack", "Position history for lag shots", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.level == null) return;
        for (Player p : mc.level.players()) {
            if (p == mc.player) continue;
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
}

