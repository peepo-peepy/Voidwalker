package com.voidwalker;

import com.mojang.blaze3d.platform.InputConstants;
import com.mojang.logging.LogUtils;
import com.voidwalker.event.EventBus;
import com.voidwalker.event.TickEvent;
import com.voidwalker.gui.ClickGUI;
import com.voidwalker.gui.Hud;
import com.voidwalker.module.ModuleManager;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;
import net.fabricmc.fabric.api.client.rendering.v1.HudRenderCallback;
import net.minecraft.client.KeyMapping;
import org.lwjgl.glfw.GLFW;
import org.slf4j.Logger;

public class VoidwalkerClient implements ClientModInitializer {
    public static final String MODID = "voidwalker";
    public static final Logger LOGGER = LogUtils.getLogger();

    public static ModuleManager moduleManager;
    public static Hud hud;
    public static ClickGUI clickGUI;
    public static KeyMapping openGuiKey;

    @Override
    public void onInitializeClient() {
        moduleManager = new ModuleManager();
        hud = new Hud();
        clickGUI = new ClickGUI();
        moduleManager.init();

        openGuiKey = KeyBindingHelper.registerKeyBinding(new KeyMapping(
            "key.voidwalker.gui",
            InputConstants.Type.KEYSYM,
            GLFW.GLFW_KEY_RIGHT_SHIFT,
            KeyMapping.Category.MISC
        ));

        ClientTickEvents.END_CLIENT_TICK.register(client -> {
            while (openGuiKey.consumeClick()) {
                if (client.screen == null) client.setScreen(clickGUI);
            }
            moduleManager.checkKeybinds();
            EventBus.INSTANCE.post(new TickEvent());
        });

        HudRenderCallback.EVENT.register((graphics, deltaTracker) -> {
            if (hud != null) hud.render(graphics);
        });

        LOGGER.info("Voidwalker loaded — {} modules", moduleManager.getModules().size());
    }
}
