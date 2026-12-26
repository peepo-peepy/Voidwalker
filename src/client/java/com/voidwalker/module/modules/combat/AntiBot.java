package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;

import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

public class AntiBot extends Module {
    private final Set<UUID> seen = new HashSet<>();

    public AntiBot() { super("AntiBot", "Filters likely bots", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.level == null) return;
        seen.clear();
        for (Player p : mc.level.players()) {
            if (p == mc.player) continue;
            boolean bot = p.getUUID() == null
                       || p.getName().getString().isEmpty()
                       || (p.getHealth() <= 0 && p.isAlive());
            if (bot && p.getUUID() != null) seen.add(p.getUUID());
        }
    }

    public boolean isBot(Player p) {
        return p.getUUID() != null && seen.contains(p.getUUID());
    }
    @Override public String getHudInfo() { return "" + seen.size(); }
}
