package com.voidwalker.module;

import com.voidwalker.event.EventBus;
import com.voidwalker.event.EventHandler;
import com.voidwalker.event.EventPriority;
import com.voidwalker.event.EventListener;
import com.voidwalker.event.TickEvent;
import com.voidwalker.util.SilentRotations;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class ModuleManager implements EventListener {
    private final List<Module> modules = new ArrayList<>();
    private final Map<String, Module> byName = new HashMap<>();

    public void init() {
        ModuleList.register(this);
        EventBus.INSTANCE.registerListener(this);
        ConfigManager.load(this);
    }

    public void add(Module module) {
        modules.add(module);
        byName.put(module.getName().toLowerCase(Locale.ROOT), module);
    }

    public void checkKeybinds() {
        for (Module module : modules) module.checkKeybind();
    }

    @EventHandler(priority = EventPriority.LOWEST)
    public void onTick(TickEvent event) {
        SilentRotations.clear();
        for (Module module : modules) {
            if (module.isEnabled()) module.onTick();
        }
    }

    public List<Module> getModules() { return modules; }

    public List<Module> getByCategory(Category category) {
        List<Module> out = new ArrayList<>();
        for (Module module : modules) {
            if (module.getCategory() == category) out.add(module);
        }
        return out;
    }

    public Module getByName(String name) {
        return byName.get(name.toLowerCase(Locale.ROOT));
    }

    public void disableAll() {
        for (Module module : modules) module.setEnabled(false);
    }

    public void saveConfig() { ConfigManager.save(this); }
    public void loadConfig() { ConfigManager.load(this); }
}
