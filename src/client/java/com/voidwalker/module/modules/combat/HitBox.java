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
