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
    private double range = 4.5;
    public double getRange() { return range; }
    public void setRange(double value) { range = Math.max(2.0, Math.min(6.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Range", 2, 6, 0.5, () -> range, this::setRange));
    }
    public KillAura() { super("KillAura", "Attacks nearby players", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        AABB box = mc.player.getBoundingBox().inflate(range);
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (box.intersects(p.getBoundingBox())) {
                mc.player.attack(p);
                break;
            }
        }
    }
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.1f", range); }
}

EOF

emit src/client/java/com/voidwalker/module/modules/combat/Velocity.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Velocity extends Module {
    private double horizontalPercent = 20.0;
    public double getHorizontalPercent() { return horizontalPercent; }
    public void setHorizontalPercent(double value) { horizontalPercent = Math.max(0, Math.min(100, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Horizontal %", 0, 100, 5, () -> horizontalPercent, this::setHorizontalPercent));
    }
    public Velocity() { super("Velocity", "Reduces knockback", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.hurtTime > 0) {
            mc.player.setDeltaMovement(
                mc.player.getDeltaMovement().x * (horizontalPercent / 100.0),
                mc.player.getDeltaMovement().y,
                mc.player.getDeltaMovement().z * (horizontalPercent / 100.0)
            );
        }
    }
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.0f%%", 100.0 - horizontalPercent); }
}

EOF

emit src/client/java/com/voidwalker/module/modules/combat/Reach.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.ai.attributes.AttributeInstance;
import net.minecraft.world.entity.ai.attributes.Attributes;

import java.util.Locale;

public class Reach extends Module {
    private static final double MIN_RANGE = 3.0;
    private static final double MAX_RANGE = 8.0;

    private double range = 6.0;
    private AttributeInstance appliedAttribute;
    private double originalBaseValue;
    private double lastAppliedValue;

    public Reach() {
        super("Reach", "Adjusts local entity interaction range", Category.COMBAT);
    }

    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Range", MIN_RANGE, MAX_RANGE, 0.5, () -> range, this::setRange));
    }

    public double getRange() {
        return range;
    }

    public void setRange(double value) {
        range = Math.max(MIN_RANGE, Math.min(MAX_RANGE,
            Math.round(value * 2.0) / 2.0));
        if (isEnabled()) applyRange();
    }

    @Override
    protected void onEnable() {
        applyRange();
    }

    @Override
    public void onTick() {
        applyRange();
    }

    private void applyRange() {
        if (mc.player == null) return;

        AttributeInstance current = mc.player.getAttribute(Attributes.ENTITY_INTERACTION_RANGE);
        if (current == null) return;

        if (appliedAttribute != current) {
            restorePreviousAttribute();
            appliedAttribute = current;
            originalBaseValue = current.getBaseValue();
        }

        current.setBaseValue(range);
        lastAppliedValue = range;
    }

    @Override
    protected void onDisable() {
        restorePreviousAttribute();
    }

    private void restorePreviousAttribute() {
        if (appliedAttribute != null) {
            // Avoid overwriting a value another feature changed after Reach.
            if (Double.compare(appliedAttribute.getBaseValue(), lastAppliedValue) == 0) {
                appliedAttribute.setBaseValue(originalBaseValue);
            }
            appliedAttribute = null;
        }
    }

    @Override
    public String getHudInfo() {
        return String.format(Locale.ROOT, "%.1f", range);
    }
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
    private double range = 12.0;
    public double getRange() { return range; }
    public void setRange(double value) { range = Math.max(3.0, Math.min(12.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Range", 3, 12, 0.5, () -> range, this::setRange));
    }

    public AutoCrystal() { super("AutoCrystal", "Detonates nearby crystals", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        AABB box = mc.player.getBoundingBox().inflate(range);
        List<EndCrystal> crystals = mc.level.getEntitiesOfClass(EndCrystal.class, box);
        for (EndCrystal c : crystals) {
            Vec3 eye = mc.player.getEyePosition();
            double d = c.position().distanceTo(eye);
            if (d < range) {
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
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.1f", range); }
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
    @Override public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        if (mc.player.getOffhandItem().is(Items.TOTEM_OF_UNDYING)) return;
        int foundSlot = -1;
        int size = mc.player.getInventory().getContainerSize();
        for (int i = 0; i < size; i++) {
            if (mc.player.getInventory().getItem(i).is(Items.TOTEM_OF_UNDYING)) { foundSlot = i; break; }
        }
        if (foundSlot < 0) return;
        int containerSlot = foundSlot < 9 ? foundSlot + 36 : foundSlot;
        mc.gameMode.handleInventoryMouseClick(mc.player.inventoryMenu.containerId, containerSlot, 40, ClickType.SWAP, mc.player);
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

EOF

emit src/client/java/com/voidwalker/module/modules/combat/BowAimbot.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.util.RotationUtil;
import net.minecraft.world.entity.player.Player;

public class BowAimbot extends Module {
    private double range = 40.0;
    public double getRange() { return range; }
    public void setRange(double value) { range = Math.max(5.0, Math.min(64.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Target range", 5, 64, 1, () -> range, this::setRange));
    }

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
            if (d < bestDist && d < range) { bestDist = d; best = p; }
        }
        if (best == null) return;
        float[] a = RotationUtil.toEntity(mc.player, best);
        mc.player.setYRot(a[0]);
        mc.player.setXRot(a[1]);
    }
    @Override public String getHudInfo() { return String.format(java.util.Locale.ROOT, "%.0f", range); }
}

EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoArmor.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.core.component.DataComponents;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.equipment.Equippable;

public class AutoArmor extends Module {
    public AutoArmor() { super("AutoArmor", "Equips best armor", Category.COMBAT); }
    @Override public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        int size = mc.player.getInventory().getContainerSize();
        for (int inv = 0; inv < size; inv++) {
            ItemStack stack = mc.player.getInventory().getItem(inv);
            Equippable equippable = stack.get(DataComponents.EQUIPPABLE);
            if (equippable == null) continue;
            int targetSlot = switch (equippable.slot()) {
                case HEAD -> 5;
                case CHEST -> 6;
                case LEGS -> 7;
                case FEET -> 8;
                default -> -1;
            };
            if (targetSlot < 0) continue;
            ItemStack current = mc.player.getItemBySlot(equippable.slot());
            if (current.isEmpty() || stack.getDamageValue() < current.getDamageValue()) {
                int containerSlot = inv < 9 ? inv + 36 : inv;
                mc.gameMode.handleInventoryMouseClick(mc.player.inventoryMenu.containerId, containerSlot, targetSlot, ClickType.SWAP, mc.player);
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
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;

public class AutoWeapon extends Module {
    private double targetRange = 5.0;
    public double getTargetRange() { return targetRange; }
    public void setTargetRange(double value) { targetRange = Math.max(2.0, Math.min(8.0, value)); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("Target range", 2, 8, 0.5, () -> targetRange, this::setTargetRange));
    }

    public AutoWeapon() { super("AutoWeapon", "Switches to best weapon", Category.COMBAT); }
    @Override public void onTick() {
        if (mc.player == null || mc.level == null) return;
        boolean targetNear = false;
        for (Player player : mc.level.players()) {
            if (player != mc.player && player.isAlive() && player.distanceTo(mc.player) < targetRange) { targetNear = true; break; }
        }
        if (!targetNear) return;
        int bestSlot = -1;
        for (int i = 0; i < 9; i++) {
            ItemStack stack = mc.player.getInventory().getItem(i);
            if (stack.is(ItemTags.SWORDS)) { bestSlot = i; break; }
        }
        if (bestSlot >= 0 && mc.player.getInventory().getSelectedSlot() != bestSlot) {
            mc.player.getInventory().setSelectedSlot(bestSlot);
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
    private int cps = 20;

    public int getCps() { return cps; }
    public void setCps(double value) { cps = (int)Math.round(Math.max(1, Math.min(20, value))); }
    @Override public java.util.List<NumberSetting> getSettings() {
        return java.util.List.of(new NumberSetting("CPS", 1, 20, 1, () -> cps, this::setCps));
    }

    public AutoClicker() { super("AutoClicker", "Rapid left-click on target", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.hitResult == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive()) {
                mc.player.attack(e);
                cooldown = Math.max(0, (int)Math.round(20.0 / cps) - 1);
            }
        }
    }
    @Override public String getHudInfo() { return cps + "cps"; }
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
    @Override public void onTick() {
        if (mc.player == null || mc.level == null || mc.gameMode == null) return;
        BlockPos base = mc.player.blockPosition();
        BlockPos[] ring = {base.offset(1, 0, 0), base.offset(-1, 0, 0), base.offset(0, 0, 1), base.offset(0, 0, -1)};
        int slot = -1;
        for (int i = 0; i < 9; i++) {
            if (mc.player.getInventory().getItem(i).is(Items.OBSIDIAN)) { slot = i; break; }
        }
        if (slot < 0) return;
        for (BlockPos pos : ring) {
            if (mc.level.getBlockState(pos).isAir()) {
                mc.player.getInventory().setSelectedSlot(slot);
                mc.gameMode.useItemOn(mc.player, InteractionHand.MAIN_HAND,
                    new BlockHitResult(pos.getCenter(), Direction.UP, pos, false));
                return;
            }
        }
    }
    @Override public String getHudInfo() { return "ring"; }
}
EOF

echo "  [combat] 15 modules done."
