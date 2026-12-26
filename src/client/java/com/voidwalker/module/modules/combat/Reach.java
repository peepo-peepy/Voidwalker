package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class Reach extends Module {
    public Reach() { super("Reach", "Extends attack range", Category.COMBAT); }
    @Override public String getHudInfo() { return "6.0"; }
}
