package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.world.entity.player.Player;

import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;

public class AntiBot extends Module {
    private boolean filterEmptyName = true;
    private boolean filterNullUuid = true;
    private boolean filterDeadAlive = true;
    private final Set<UUID> bots = new HashSet<>();

    public AntiBot() { super("AntiBot", "Filters likely bots from targeting", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new BoolSetting("Empty name", () -> filterEmptyName, v -> filterEmptyName = v),
            new BoolSetting("Missing UUID", () -> filterNullUuid, v -> filterNullUuid = v),
            new BoolSetting("Dead but alive", () -> filterDeadAlive, v -> filterDeadAlive = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.level == null) return;
        bots.clear();
        for (Player p : mc.level.players()) {
            if (p == mc.player) continue;
            boolean bot = false;
            if (filterNullUuid && p.getUUID() == null) bot = true;
            if (filterEmptyName && p.getName().getString().isEmpty()) bot = true;
            if (filterDeadAlive && p.getHealth() <= 0 && p.isAlive()) bot = true;
            if (bot && p.getUUID() != null) bots.add(p.getUUID());
        }
    }

    public boolean isBot(Player p) { return p.getUUID() != null && bots.contains(p.getUUID()); }

    @Override public String getHudInfo() { return "" + bots.size(); }
}
