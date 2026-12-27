#!/usr/bin/env bash
# combat domain — Fabric 1.21.11, sourced by gen/main.sh

echo "  [combat] generating 15 modules..."

emit src/client/java/com/voidwalker/module/modules/combat/KillAura.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class KillAura extends Module {
    private double range = 4.2;
    private double cps = 8.0;
    private double hitChance = 85.0;
    private boolean silent = true;
    private boolean visibleCheck = true;
    private boolean weaponOnly = true;
    private double rotationSpeed = 0.55;
    private double jitter = 1.5;

    private int attackCooldown = 0;
    private float[] aimRot = null;
    private final Random random = new Random();

    public KillAura() { super("KillAura", "Attacks nearby players (silent rotations)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Range", 2.0, 6.0, 0.1, () -> range, v -> range = clamp(v, 2.0, 6.0)),
            new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)),
            new NumberSetting("Hit chance %", 0, 100, 5, () -> hitChance, v -> hitChance = clamp(v, 0, 100)),
            new BoolSetting("Silent rotations", () -> silent, v -> silent = v),
            new BoolSetting("Visible check", () -> visibleCheck, v -> visibleCheck = v),
            new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v),
            new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)),
            new NumberSetting("Aim jitter", 0.0, 5.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 5))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (attackCooldown > 0) attackCooldown--;

        if (weaponOnly) {
            var hand = mc.player.getMainHandItem();
            if (!hand.is(ItemTags.SWORDS) && !hand.is(ItemTags.AXES)) {
                aimRot = null;
                return;
            }
        }

        Player target = findTarget();
        if (target == null) { aimRot = null; return; }

        Vec3 point = target.position().add(0, target.getEyeHeight() * 0.85, 0);
        float[] desired = RotationUtil.toPoint(mc.player, point);

        if (silent) {
            float[] view = new float[]{ mc.player.getYRot(), mc.player.getXRot() };
            if (aimRot == null) aimRot = view;
            aimRot = RotationUtil.stepToward(aimRot, desired, (float) rotationSpeed);
            float jy = jitter > 0 ? RotationUtil.jitter(random, (float) jitter) : 0f;
            float jp = jitter > 0 ? RotationUtil.jitter(random, (float) jitter * 0.5f) : 0f;
            SilentRotations.set(RotationUtil.wrapDegrees(aimRot[0] + jy), aimRot[1] + jp);

            if (Math.abs(RotationUtil.wrapDegrees(desired[0] - aimRot[0])) > 8f) return;
        } else {
            mc.player.setYRot(desired[0]);
            mc.player.setXRot(desired[1]);
        }

        if (mc.player.getAttackStrengthScale(0.5f) < 0.95f) return;
        if (attackCooldown > 0) return;
        if (random.nextDouble() * 100.0 > hitChance) return;

        mc.player.attack(target);
        attackCooldown = Math.max(0, (int) Math.round(20.0 / cps) - 1);
    }

    private Player findTarget() {
        AABB box = mc.player.getBoundingBox().inflate(range, range * 0.5, range);
        Player best = null;
        double bestDist = Double.MAX_VALUE;
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (!box.intersects(p.getBoundingBox())) continue;
            double d = p.distanceToSqr(mc.player);
            if (d >= bestDist) continue;
            if (visibleCheck && !RotationUtil.hasLineOfSight(mc.player, p.getEyePosition())) continue;
            bestDist = d;
            best = p;
        }
        return best;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.1f", range); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Velocity.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class Velocity extends Module {
    private double horizontal = 15.0;
    private double vertical = 100.0;
    private double chance = 100.0;
    private boolean onlyOnGround = false;
    private final Random random = new Random();

    public Velocity() { super("Velocity", "Reduces knockback (client-side, silent)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Horizontal %", 0, 100, 5, () -> horizontal, v -> horizontal = clamp(v, 0, 100)),
            new NumberSetting("Vertical %", 0, 100, 5, () -> vertical, v -> vertical = clamp(v, 0, 100)),
            new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)),
            new BoolSetting("Only on ground", () -> onlyOnGround, v -> onlyOnGround = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (mc.player.hurtTime <= 0) return;
        if (onlyOnGround && !mc.player.onGround()) return;
        if (random.nextDouble() * 100.0 > chance) return;

        var motion = mc.player.getDeltaMovement();
        mc.player.setDeltaMovement(
            motion.x * (horizontal / 100.0),
            motion.y * (vertical / 100.0),
            motion.z * (horizontal / 100.0)
        );
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0f%%", 100.0 - horizontal); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Reach.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.world.entity.ai.attributes.AttributeInstance;
import net.minecraft.world.entity.ai.attributes.Attributes;

import java.util.List;
import java.util.Locale;

public class Reach extends Module {
    private double entityRange = 3.2;
    private double blockRange = 4.6;

    private AttributeInstance entityAttr;
    private AttributeInstance blockAttr;
    private double entityOriginal;
    private double blockOriginal;
    private double entityApplied;
    private double blockApplied;

    public Reach() { super("Reach", "Adjusts local interaction range attributes", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Entity range", 3.0, 4.0, 0.1, () -> entityRange,
                v -> { entityRange = clamp(v, 3.0, 4.0); if (isEnabled()) apply(); }),
            new NumberSetting("Block range", 4.5, 5.5, 0.1, () -> blockRange,
                v -> { blockRange = clamp(v, 4.5, 5.5); if (isEnabled()) apply(); })
        );
    }

    @Override protected void onEnable() { apply(); }
    @Override protected void onDisable() { restore(); }
    @Override public void onTick() { apply(); }

    private void apply() {
        if (mc.player == null) return;

        AttributeInstance entity = mc.player.getAttribute(Attributes.ENTITY_INTERACTION_RANGE);
        if (entity != null) {
            if (entity != entityAttr) {
                entityAttr = entity;
                entityOriginal = entity.getBaseValue();
            }
            entity.setBaseValue(entityRange);
            entityApplied = entityRange;
        }

        AttributeInstance block = mc.player.getAttribute(Attributes.BLOCK_INTERACTION_RANGE);
        if (block != null) {
            if (block != blockAttr) {
                blockAttr = block;
                blockOriginal = block.getBaseValue();
            }
            block.setBaseValue(blockRange);
            blockApplied = blockRange;
        }
    }

    private void restore() {
        if (entityAttr != null && Double.compare(entityAttr.getBaseValue(), entityApplied) == 0) {
            entityAttr.setBaseValue(entityOriginal);
        }
        if (blockAttr != null && Double.compare(blockAttr.getBaseValue(), blockApplied) == 0) {
            blockAttr.setBaseValue(blockOriginal);
        }
        entityAttr = null;
        blockAttr = null;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.1f", entityRange); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Criticals.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.world.entity.player.Player;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class Criticals extends Module {
    private double chance = 60.0;
    private double radius = 4.0;
    private boolean requireTarget = true;
    private int cooldown = 0;
    private final Random random = new Random();

    public Criticals() { super("Criticals", "Jump crits when a target is close (visible)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)),
            new NumberSetting("Radius", 2.0, 6.0, 0.5, () -> radius, v -> radius = clamp(v, 2.0, 6.0)),
            new BoolSetting("Require target", () -> requireTarget, v -> requireTarget = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (!mc.player.onGround()) return;
        if (requireTarget && !hasTarget()) return;
        if (random.nextDouble() * 100.0 > chance) return;

        mc.player.jumpFromGround();
        cooldown = 10;
    }

    private boolean hasTarget() {
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            if (p.distanceToSqr(mc.player) <= radius * radius) return true;
        }
        return false;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0f%%", chance); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/TriggerBot.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.EntityHitResult;

import java.util.List;
import java.util.Random;

public class TriggerBot extends Module {
    private int delayTicks = 2;
    private double chance = 90.0;
    private double cps = 10.0;
    private boolean weaponOnly = false;
    private boolean playersOnly = true;

    private int reaction = 0;
    private int attackCooldown = 0;
    private Entity lastTarget = null;
    private final Random random = new Random();

    public TriggerBot() { super("TriggerBot", "Attacks the entity under the crosshair", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Reaction delay", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10)),
            new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)),
            new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)),
            new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v),
            new BoolSetting("Players only", () -> playersOnly, v -> playersOnly = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (attackCooldown > 0) attackCooldown--;

        if (!(mc.hitResult instanceof EntityHitResult ehr)) {
            lastTarget = null;
            reaction = 0;
            return;
        }
        Entity target = ehr.getEntity();
        if (target == mc.player || !target.isAlive()) { lastTarget = null; return; }
        if (playersOnly && !(target instanceof Player)) return;

        if (weaponOnly) {
            var hand = mc.player.getMainHandItem();
            if (!hand.is(ItemTags.SWORDS) && !hand.is(ItemTags.AXES)) return;
        }

        if (target != lastTarget) {
            lastTarget = target;
            reaction = delayTicks + (delayTicks > 0 ? random.nextInt(delayTicks + 1) : 0);
        }
        if (reaction > 0) { reaction--; return; }
        if (attackCooldown > 0) return;
        if (mc.player.getAttackStrengthScale(0.5f) < 0.9f) return;
        if (random.nextDouble() * 100.0 > chance) return;

        mc.player.attack(target);
        attackCooldown = Math.max(0, (int) Math.round(20.0 / cps) - 1);
    }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoCrystal.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class AutoCrystal extends Module {
    private double range = 8.0;
    private int delayTicks = 2;
    private boolean silent = true;
    private double rotationSpeed = 0.6;
    private double jitter = 1.0;

    private int cooldown = 0;
    private float[] aimRot = null;
    private final Random random = new Random();

    public AutoCrystal() { super("AutoCrystal", "Detonates nearby crystals (silent rotation)", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Range", 3.0, 12.0, 0.5, () -> range, v -> range = clamp(v, 3.0, 12.0)),
            new NumberSetting("Delay ticks", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10)),
            new BoolSetting("Silent rotations", () -> silent, v -> silent = v),
            new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)),
            new NumberSetting("Aim jitter", 0.0, 4.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0.0, 4.0))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (cooldown > 0) cooldown--;

        AABB box = mc.player.getBoundingBox().inflate(range);
        List<EndCrystal> crystals = mc.level.getEntitiesOfClass(EndCrystal.class, box);
        EndCrystal target = null;
        double best = Double.MAX_VALUE;
        for (EndCrystal c : crystals) {
            double d = c.distanceToSqr(mc.player);
            if (d < best) { best = d; target = c; }
        }
        if (target == null) { aimRot = null; return; }

        Vec3 point = target.getBoundingBox().getCenter();
        float[] desired = RotationUtil.toPoint(mc.player, point);

        if (silent) {
            float[] view = new float[]{ mc.player.getYRot(), mc.player.getXRot() };
            if (aimRot == null) aimRot = view;
            aimRot = RotationUtil.stepToward(aimRot, desired, (float) rotationSpeed);
            float jy = jitter > 0 ? RotationUtil.jitter(random, (float) jitter) : 0f;
            SilentRotations.set(RotationUtil.wrapDegrees(aimRot[0] + jy), aimRot[1]);
            if (Math.abs(RotationUtil.wrapDegrees(desired[0] - aimRot[0])) > 10f) return;
        } else {
            mc.player.setYRot(desired[0]);
            mc.player.setXRot(desired[1]);
        }

        if (cooldown > 0) return;
        mc.player.attack(target);
        cooldown = delayTicks;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.1f", range); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoTotem.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.Items;

import java.util.List;
import java.util.Random;

public class AutoTotem extends Module {
    private int minDelay = 3;
    private int maxDelay = 8;
    private boolean onlyWhenNoScreen = true;
    private boolean requireDamage = false;

    private int cooldown = 0;
    private final Random random = new Random();

    public AutoTotem() { super("AutoTotem", "Keeps a totem in the offhand", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Min delay", 1, 10, 1, () -> minDelay, v -> minDelay = (int) clamp(v, 1, 20)),
            new NumberSetting("Max delay", 1, 20, 1, () -> maxDelay, v -> maxDelay = (int) clamp(v, minDelay, 40)),
            new BoolSetting("Only when no GUI", () -> onlyWhenNoScreen, v -> onlyWhenNoScreen = v),
            new BoolSetting("Only when hurt", () -> requireDamage, v -> requireDamage = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (onlyWhenNoScreen && mc.screen != null) return;
        if (mc.player.getOffhandItem().is(Items.TOTEM_OF_UNDYING)) return;
        if (requireDamage && mc.player.getHealth() > 10.0f) return;

        int size = mc.player.getInventory().getContainerSize();
        int found = -1;
        for (int i = 0; i < size; i++) {
            if (mc.player.getInventory().getItem(i).is(Items.TOTEM_OF_UNDYING)) { found = i; break; }
        }
        if (found < 0) return;

        int containerSlot = found < 9 ? found + 36 : found;
        mc.gameMode.handleInventoryMouseClick(
            mc.player.inventoryMenu.containerId,
            containerSlot,
            40,
            ClickType.SWAP,
            mc.player
        );
        cooldown = minDelay + random.nextInt(Math.max(1, maxDelay - minDelay + 1));
    }

    @Override public String getHudInfo() { return "on"; }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AntiBot.java <<'EOF'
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
EOF

emit src/client/java/com/voidwalker/module/modules/combat/HitBox.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;

import java.util.List;
import java.util.Locale;

public class HitBox extends Module {
    public static volatile float expansion = 0.0f;

    private double amount = 0.1;

    public HitBox() { super("HitBox", "Expands player hitboxes client-side", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Expansion", 0.0, 0.5, 0.05, () -> amount, v -> {
                amount = clamp(v, 0.0, 0.5);
                if (isEnabled()) expansion = (float) amount;
            })
        );
    }

    @Override protected void onEnable() { expansion = (float) amount; }
    @Override protected void onDisable() { expansion = 0.0f; }
    @Override public void onTick() { expansion = isEnabled() ? (float) amount : 0.0f; }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.2f", amount); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Backtrack.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.Vec3;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public class Backtrack extends Module {
    private final Map<UUID, Deque<Vec3>> history = new HashMap<>();
    private int maxTicks = 12;
    private double maxDistance = 32.0;

    public Backtrack() { super("Backtrack", "Position history for lag shots", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("History ticks", 1, 40, 1, () -> maxTicks, v -> maxTicks = (int) clamp(v, 1, 40)),
            new NumberSetting("Max distance", 8, 64, 4, () -> maxDistance, v -> maxDistance = clamp(v, 8, 64))
        );
    }

    @Override
    public void onTick() {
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
EOF

emit src/client/java/com/voidwalker/module/modules/combat/BowAimbot.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.BowItem;
import net.minecraft.world.phys.Vec3;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class BowAimbot extends Module {
    private double range = 32.0;
    private double rotationSpeed = 0.6;
    private double jitter = 1.0;
    private boolean silent = true;

    private float[] aimRot = null;
    private final Random random = new Random();

    public BowAimbot() { super("BowAimbot", "Aims the bow at the nearest target", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Target range", 5, 64, 1, () -> range, v -> range = clamp(v, 5, 64)),
            new BoolSetting("Silent rotations", () -> silent, v -> silent = v),
            new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)),
            new NumberSetting("Aim jitter", 0.0, 4.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 4))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (!(mc.player.getUseItem().getItem() instanceof BowItem)) { aimRot = null; return; }

        Player best = null;
        double bestDist = Double.MAX_VALUE;
        for (Player p : mc.level.players()) {
            if (p == mc.player || !p.isAlive()) continue;
            double d = p.distanceToSqr(mc.player);
            if (d < bestDist && d < range * range) { bestDist = d; best = p; }
        }
        if (best == null) { aimRot = null; return; }

        Vec3 point = best.getEyePosition().add(0, -0.1, 0);
        float[] desired = RotationUtil.toPoint(mc.player, point);

        if (silent) {
            float[] view = new float[]{ mc.player.getYRot(), mc.player.getXRot() };
            if (aimRot == null) aimRot = view;
            aimRot = RotationUtil.stepToward(aimRot, desired, (float) rotationSpeed);
            float jy = jitter > 0 ? RotationUtil.jitter(random, (float) jitter) : 0f;
            SilentRotations.set(RotationUtil.wrapDegrees(aimRot[0] + jy), aimRot[1]);
        } else {
            mc.player.setYRot(desired[0]);
            mc.player.setXRot(desired[1]);
        }
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0f", range); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoArmor.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.core.component.DataComponents;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.equipment.Equippable;

import java.util.List;
import java.util.Random;

public class AutoArmor extends Module {
    private int delayTicks = 3;
    private boolean onlyWhenNoScreen = true;
    private int cooldown = 0;
    private final Random random = new Random();

    public AutoArmor() { super("AutoArmor", "Equips the best armor from the inventory", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Delay ticks", 1, 20, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 1, 20)),
            new BoolSetting("Only when no GUI", () -> onlyWhenNoScreen, v -> onlyWhenNoScreen = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (onlyWhenNoScreen && mc.screen != null) return;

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
            boolean better;
            if (current.isEmpty()) {
                better = true;
            } else {
                int newRemaining = stack.getMaxDamage() - stack.getDamageValue();
                int oldRemaining = current.getMaxDamage() - current.getDamageValue();
                better = stack.getMaxDamage() == 0 || newRemaining > oldRemaining + 5;
            }
            if (!better) continue;

            int containerSlot = inv < 9 ? inv + 36 : inv;
            mc.gameMode.handleInventoryMouseClick(
                mc.player.inventoryMenu.containerId,
                containerSlot,
                targetSlot,
                ClickType.SWAP,
                mc.player
            );
            cooldown = delayTicks + random.nextInt(delayTicks + 1);
            return;
        }
    }

    @Override public String getHudInfo() { return "auto"; }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoWeapon.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;

import java.util.List;
import java.util.Random;

public class AutoWeapon extends Module {
    private double targetRange = 5.0;
    private int delayTicks = 2;
    private int cooldown = 0;
    private final Random random = new Random();

    public AutoWeapon() { super("AutoWeapon", "Switches to the best melee weapon in the hotbar", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Target range", 2.0, 8.0, 0.5, () -> targetRange, v -> targetRange = clamp(v, 2.0, 8.0)),
            new NumberSetting("Delay ticks", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10))
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (cooldown > 0) { cooldown--; return; }

        boolean targetNear = false;
        for (Player player : mc.level.players()) {
            if (player != mc.player && player.isAlive()
                    && player.distanceToSqr(mc.player) <= targetRange * targetRange) {
                targetNear = true;
                break;
            }
        }
        if (!targetNear) return;

        var hand = mc.player.getMainHandItem();
        if (hand.is(ItemTags.SWORDS) || hand.is(ItemTags.AXES)) return;

        int bestSlot = -1;
        for (int i = 0; i < 9; i++) {
            ItemStack stack = mc.player.getInventory().getItem(i);
            if (stack.is(ItemTags.SWORDS)) { bestSlot = i; break; }
        }
        if (bestSlot < 0) {
            for (int i = 0; i < 9; i++) {
                ItemStack stack = mc.player.getInventory().getItem(i);
                if (stack.is(ItemTags.AXES)) { bestSlot = i; break; }
            }
        }
        if (bestSlot >= 0 && mc.player.getInventory().getSelectedSlot() != bestSlot) {
            mc.player.getInventory().setSelectedSlot(bestSlot);
            cooldown = delayTicks + random.nextInt(delayTicks + 1);
        }
    }

    @Override public String getHudInfo() { return "melee"; }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/AutoClicker.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.EntityHitResult;

import java.util.List;
import java.util.Locale;
import java.util.Random;

public class AutoClicker extends Module {
    private double cps = 10.0;
    private double jitter = 2.0;
    private boolean randomize = true;
    private boolean weaponOnly = true;
    private boolean requireTarget = true;

    private int cooldown = 0;
    private final Random random = new Random();

    public AutoClicker() { super("AutoClicker", "Clicks at a human-like CPS while on a target", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)),
            new NumberSetting("CPS jitter", 0, 5, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 5)),
            new BoolSetting("Randomize", () -> randomize, v -> randomize = v),
            new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v),
            new BoolSetting("Require target", () -> requireTarget, v -> requireTarget = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null) return;
        if (cooldown > 0) { cooldown--; return; }

        if (weaponOnly) {
            var hand = mc.player.getMainHandItem();
            if (!hand.is(ItemTags.SWORDS) && !hand.is(ItemTags.AXES)) return;
        }

        Entity target = null;
        if (mc.hitResult instanceof EntityHitResult ehr) {
            Entity e = ehr.getEntity();
            if (e != mc.player && e.isAlive() && e instanceof Player) target = e;
        }
        if (requireTarget && target == null) return;
        if (mc.player.getAttackStrengthScale(0.5f) < 0.9f) return;

        if (target != null) mc.player.attack(target);

        double effective = cps + (randomize ? (random.nextDouble() * 2.0 - 1.0) * jitter : 0.0);
        effective = clamp(effective, 1.0, 20.0);
        cooldown = Math.max(0, (int) Math.round(20.0 / effective) - 1);
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0fcps", cps); }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Surround.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.item.Items;
import net.minecraft.world.phys.BlockHitResult;

import java.util.List;

public class Surround extends Module {
    private int placeDelay = 2;
    private boolean onlyStandingStill = true;
    private int cooldown = 0;

    public Surround() { super("Surround", "Places an obsidian ring around the player", Category.COMBAT); }

    @Override
    public List<Setting> getSettings() {
        return List.of(
            new NumberSetting("Place delay", 1, 10, 1, () -> placeDelay, v -> placeDelay = (int) clamp(v, 1, 10)),
            new BoolSetting("Standing still", () -> onlyStandingStill, v -> onlyStandingStill = v)
        );
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null || mc.gameMode == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (!mc.player.onGround()) return;
        if (onlyStandingStill && mc.player.getDeltaMovement().horizontalDistanceSqr() > 0.0025) return;

        BlockPos base = mc.player.blockPosition();
        BlockPos[] ring = {
            base.offset(1, 0, 0), base.offset(-1, 0, 0),
            base.offset(0, 0, 1), base.offset(0, 0, -1)
        };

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
                cooldown = placeDelay;
                return;
            }
        }
    }

    @Override public String getHudInfo() { return "ring"; }

    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

echo "  [combat] 15 modules done."
