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

