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
