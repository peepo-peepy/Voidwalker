package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;

public class HitBox extends Module {
    public HitBox() { super("HitBox", "Expands entity hitboxes", Category.COMBAT); }
    @Override public String getHudInfo() { return "0.2"; }
}
