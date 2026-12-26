#!/usr/bin/env bash
# combat domain — Fabric 1.21.11, sourced by gen/main.sh

echo "  [combat] generating 15 modules..."

emit src/client/java/com/voidwalker/module/modules/combat/KillAura.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.AABB;

public class KillAura extends Module {
    public KillAura() { super("KillAura", "Attacks nearby players", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        double range = 4.5;
        AABB box = mc.player.getBoundingBox().inflate(range);
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (box.intersects(p.getBoundingBox())) {
                mc.player.attack(p);
                break;
            }
        }
    }
    @Override public String getHudInfo() { return "4.5"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Velocity.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Velocity extends Module {
    public Velocity() { super("Velocity", "Reduces knockback", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.hurtTime > 0) {
            mc.player.setDeltaMovement(
                mc.player.getDeltaMovement().x * 0.2,
                mc.player.getDeltaMovement().y,
                mc.player.getDeltaMovement().z * 0.2
            );
        }
    }
    @Override public String getHudInfo() { return "80%"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Reach.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Reach extends Module {
    public Reach() { super("Reach", "Extends attack range", Category.COMBAT); }
    @Override public String getHudInfo() { return "6.0"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Criticals.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Criticals extends Module {
    public Criticals() { super("Criticals", "Always critical hits", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.onGround() && mc.player.getDeltaMovement().y == 0) {
            mc.player.jumpFromGround();
        }
    }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/TriggerBot.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.phys.EntityHitResult;

public class TriggerBot extends Module {
    public TriggerBot() { super("TriggerBot", "Auto-attacks when looking at entity", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.hitResult == null) return;
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive()) mc.player.attack(e);
        }
    }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoCrystal.java <<'EOF'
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
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoTotem.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;

public class AutoTotem extends Module {
    public AutoTotem() { super("AutoTotem", "Keeps a totem in offhand", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        ItemStack offhand = mc.player.getOffhandItem();
        if (offhand.is(Items.TOTEM_OF_UNDYING)) return;

        int foundSlot = -1;
        for (int i = 0; i < mc.player.getInventory().items.size(); i++) {
            if (mc.player.getInventory().items.get(i).is(Items.TOTEM_OF_UNDYING)) {
                foundSlot = i;
                break;
            }
        }
        if (foundSlot < 0) return;

        int containerSlot = foundSlot < 9 ? foundSlot + 36 : foundSlot;
        mc.gameMode.handleInventoryMouseClick(
            mc.player.inventoryMenu.containerId,
            containerSlot,
            40,
            ClickType.SWAP,
            mc.player
        );
    }
    @Override public String getHudInfo() { return "on"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AntiBot.java <<'EOF'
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
EOF

emit src/client/java/com/voidwalker/module/modules/combat/HitBox.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class HitBox extends Module {
    public HitBox() { super("HitBox", "Expands entity hitboxes", Category.COMBAT); }
    @Override public String getHudInfo() { return "0.2"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Backtrack.java <<'EOF'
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
    private static final int MAX_TICKS = 12;

    public Backtrack() { super("Backtrack", "Position history for lag shots", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.level == null) return;
        for (Player p : mc.level.players()) {
            if (p == mc.player) continue;
            Deque<Vec3> q = history.computeIfAbsent(p.getUUID(), k -> new ArrayDeque<>());
            q.addLast(p.position());
            while (q.size() > MAX_TICKS) q.removeFirst();
        }
    }

    public Vec3 delayedPosition(Player p) {
        Deque<Vec3> q = history.get(p.getUUID());
        if (q == null || q.isEmpty()) return p.position();
        return q.peekFirst();
    }
    @Override public String getHudInfo() { return "" + MAX_TICKS; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/BowAimbot.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.util.RotationUtil;
import net.minecraft.world.entity.player.Player;

public class BowAimbot extends Module {
    public BowAimbot() { super("BowAimbot", "Aims bow at nearest target", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (!mc.player.isUsingItem()) return;

        Player best = null;
        double bestDist = Double.MAX_VALUE;
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            double d = p.distanceTo(mc.player);
            if (d < bestDist && d < 40.0) { bestDist = d; best = p; }
        }
        if (best == null) return;
        float[] a = RotationUtil.toEntity(mc.player, best);
        mc.player.setYRot(a[0]);
        mc.player.setXRot(a[1]);
    }
    @Override public String getHudInfo() { return "40"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoArmor.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ArmorItem;
import net.minecraft.world.item.ItemStack;

public class AutoArmor extends Module {
    public AutoArmor() { super("AutoArmor", "Equips best armor", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        for (int inv = 0; inv < mc.player.getInventory().items.size(); inv++) {
            ItemStack s = mc.player.getInventory().items.get(inv);
            if (!(s.getItem() instanceof ArmorItem ai)) continue;
            int targetSlot = switch (ai.getEquipmentSlot()) {
                case HEAD -> 5;
                case CHEST -> 6;
                case LEGS -> 7;
                case FEET -> 8;
                default -> -1;
            };
            if (targetSlot < 0) continue;
            ItemStack cur = mc.player.getInventory().armor.get(targetSlot - 5);
            if (cur.isEmpty() || s.getDamageValue() < cur.getDamageValue()) {
                int containerSlot = inv < 9 ? inv + 36 : inv;
                mc.gameMode.handleInventoryMouseClick(
                    mc.player.inventoryMenu.containerId,
                    containerSlot,
                    targetSlot,
                    ClickType.SWAP,
                    mc.player
                );
                return;
            }
        }
    }
    @Override public String getHudInfo() { return "auto"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoWeapon.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.AxeItem;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.SwordItem;

public class AutoWeapon extends Module {
    public AutoWeapon() { super("AutoWeapon", "Switches to best weapon", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        boolean targetNear = false;
        for (Player p : mc.level.players()) {
            if (p != mc.player && p.isAlive() && p.distanceTo(mc.player) < 5.0) {
                targetNear = true; break;
            }
        }
        if (!targetNear) return;

        int bestSlot = -1;
        int bestScore = 0;
        for (int i = 0; i < 9; i++) {
            ItemStack s = mc.player.getInventory().items.get(i);
            int score = 0;
            if (s.getItem() instanceof SwordItem sw) score = (int) sw.getDamage();
            else if (s.getItem() instanceof AxeItem ax) score = (int) ax.getDamage() - 1;
            if (score > bestScore) { bestScore = score; bestSlot = i; }
        }
        if (bestSlot >= 0 && mc.player.getInventory().selected != bestSlot) {
            mc.player.getInventory().selected = bestSlot;
        }
    }
    @Override public String getHudInfo() { return "melee"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoClicker.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.phys.EntityHitResult;

public class AutoClicker extends Module {
    private int cooldown = 0;
    private static final int DELAY_TICKS = 1;

    public AutoClicker() { super("AutoClicker", "Rapid left-click on target", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.hitResult == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive()) {
                mc.player.attack(e);
                cooldown = DELAY_TICKS;
            }
        }
    }
    @Override public String getHudInfo() { return "20cps"; }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Surround.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.item.Items;
import net.minecraft.world.phys.BlockHitResult;

public class Surround extends Module {
    public Surround() { super("Surround", "Places obsidian ring around player", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null || mc.gameMode == null) return;
        BlockPos base = mc.player.blockPosition();
        BlockPos[] ring = {
            base.offset(1, 0, 0), base.offset(-1, 0, 0),
            base.offset(0, 0, 1), base.offset(0, 0, -1)
        };
        int slot = -1;
        for (int i = 0; i < 9; i++) {
            if (mc.player.getInventory().items.get(i).is(Items.OBSIDIAN)) {
                slot = i; break;
            }
        }
        if (slot < 0) return;
        for (BlockPos p : ring) {
            if (mc.level.getBlockState(p).isAir()) {
                mc.player.getInventory().selected = slot;
                mc.gameMode.useItemOn(mc.player, mc.level,
                    mc.player.getMainHandItem(),
                    InteractionHand.MAIN_HAND,
                    new BlockHitResult(p.getCenter(), Direction.UP, p, false));
                return;
            }
        }
    }
    @Override public String getHudInfo() { return "ring"; }
}
EOF

echo "  [combat] 15 modules done."
