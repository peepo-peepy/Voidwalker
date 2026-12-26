package com.voidwalker.module;

import com.voidwalker.module.modules.combat.*;
import com.voidwalker.module.modules.movement.*;
import com.voidwalker.module.modules.player.*;
import com.voidwalker.module.modules.render.*;
import com.voidwalker.module.modules.misc.*;

import java.util.ArrayList;
import java.util.List;

public class ModuleManager {
    private final List<Module> modules = new ArrayList<>();

    public void init() {
        // combat
        add(new AntiBot());
        add(new AutoArmor());
        add(new AutoClicker());
        add(new AutoCrystal());
        add(new AutoTotem());
        add(new AutoWeapon());
        add(new Backtrack());
        add(new BowAimbot());
        add(new Criticals());
        add(new HitBox());
        add(new KillAura());
        add(new Reach());
        add(new Surround());
        add(new TriggerBot());
        add(new Velocity());
    }

    public void tick() {
        for (Module m : modules) {
            m.checkKeybind();
            if (m.isEnabled()) m.onTick();
        }
    }

    private void add(Module m) { modules.add(m); }
    public List<Module> getModules() { return modules; }

    public List<Module> getByCategory(Category c) {
        List<Module> out = new ArrayList<>();
        for (Module m : modules) if (m.getCategory() == c) out.add(m);
        return out;
    }

    public Module getByName(String name) {
        for (Module m : modules) if (m.getName().equalsIgnoreCase(name)) return m;
        return null;
    }

    public void disableAll() {
        for (Module m : modules) m.setEnabled(false);
    }
}
