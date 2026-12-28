package com.voidwalker.module;

import com.voidwalker.module.modules.combat.*;

public final class ModuleList {
    private ModuleList() {}

    public static void register(ModuleManager mm) {
        // combat
        mm.add(new AntiBot());
        mm.add(new AutoArmor());
        mm.add(new AutoClicker());
        mm.add(new AutoCrystal());
        mm.add(new AutoTotem());
        mm.add(new AutoWeapon());
        mm.add(new Backtrack());
        mm.add(new BowAimbot());
        mm.add(new Criticals());
        mm.add(new HitBox());
        mm.add(new KillAura());
        mm.add(new Reach());
        mm.add(new Surround());
        mm.add(new TriggerBot());
        mm.add(new Velocity());
    }
}
