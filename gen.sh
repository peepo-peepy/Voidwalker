#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

emit() {
  local path="$1"; mkdir -p "$(dirname "$path")"
  cat > "$path"; echo "  wrote $path"
}

echo "generating Voidwalker tree (Fabric 1.21.11) — Vape-style GUI..."

# remove legacy global font override (black-screen risk on resource reload)
rm -f src/main/resources/assets/minecraft/font/default.json
rm -f src/main/resources/assets/minecraft/font/inter.ttf
if [ "${USE_INTER:-0}" != "1" ]; then
  rm -rf src/main/resources/assets/voidwalker/font
fi

# ════════════════════════════════════════════════════════════
# BUILD FILES
# ════════════════════════════════════════════════════════════
emit build.gradle <<'EOF'
plugins {
    id 'fabric-loom' version '1.17-SNAPSHOT'
    id 'maven-publish'
}
version = project.mod_version
group = project.maven_group
base { archivesName = project.archives_base_name }
repositories { mavenCentral() }
loom {
    splitEnvironmentSourceSets()
    mods {
        "voidwalker" {
            sourceSet sourceSets.main
            sourceSet sourceSets.client
        }
    }
}
dependencies {
    minecraft "com.mojang:minecraft:${project.minecraft_version}"
    mappings loom.officialMojangMappings()
    modImplementation "net.fabricmc:fabric-loader:${project.loader_version}"
    modImplementation "net.fabricmc.fabric-api:fabric-api:${project.fabric_version}"
}
java {
    withSourcesJar()
    sourceCompatibility = JavaVersion.VERSION_21
    targetCompatibility = JavaVersion.VERSION_21
}
processResources {
    inputs.property "version", project.version
    filesMatching("fabric.mod.json") { expand "version": project.version }
}
jar {
    from("LICENSE") { rename { "${it}_${project.base.archivesName.get()}" } }
}
EOF

emit gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx3G
org.gradle.daemon=false
minecraft_version=1.21.11
loader_version=0.19.3
fabric_version=0.141.6+1.21.11
mod_version=1.0.0
maven_group=com.voidwalker
archives_base_name=voidwalker
EOF

emit settings.gradle <<'EOF'
pluginManagement {
    repositories {
        maven { name = 'Fabric'; url = 'https://maven.fabricmc.net/' }
        gradlePluginPortal()
    }
}
rootProject.name = 'voidwalker'
EOF

emit .gitignore <<'EOF'
run/
.gradle/
build/
*.class
*.log
.idea/
*.iml
EOF

emit src/main/resources/fabric.mod.json <<'EOF'
{
  "schemaVersion": 1,
  "id": "voidwalker",
  "version": "${version}",
  "name": "Voidwalker",
  "description": "voidwalker client",
  "authors": [],
  "license": "All Rights Reserved",
  "environment": "client",
  "entrypoints": {
    "client": ["com.voidwalker.VoidwalkerClient"]
  },
  "mixins": ["mixins.voidwalker.json"],
  "depends": {
    "fabricloader": ">=0.19.0",
    "minecraft": "~1.21.11",
    "java": ">=21",
    "fabric-api": "*"
  }
}
EOF

# ════════════════════════════════════════════════════════════
# CLIENT ENTRY
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/VoidwalkerClient.java <<'EOF'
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
EOF

# ════════════════════════════════════════════════════════════
# UTIL
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/util/SilentRotations.java <<'EOF'
package com.voidwalker.util;

public final class SilentRotations {
    private static float yaw = Float.NaN;
    private static float pitch = Float.NaN;
    private static float savedYaw;
    private static float savedPitch;
    private static boolean saved;

    private SilentRotations() {}

    public static void set(float y, float p) { yaw = y; pitch = p; }
    public static void clear() { yaw = Float.NaN; pitch = Float.NaN; }
    public static boolean isSet() { return !Float.isNaN(yaw) && !Float.isNaN(pitch); }
    public static float getYaw() { return yaw; }
    public static float getPitch() { return pitch; }
    public static void save(float y, float p) { savedYaw = y; savedPitch = p; saved = true; }
    public static float[] restore() { saved = false; return new float[]{ savedYaw, savedPitch }; }
    public static boolean hasSaved() { return saved; }
}
EOF

emit src/client/java/com/voidwalker/util/RotationUtil.java <<'EOF'
package com.voidwalker.util;

import net.minecraft.world.entity.Entity;
import net.minecraft.world.level.ClipContext;
import net.minecraft.world.phys.BlockHitResult;
import net.minecraft.world.phys.HitResult;
import net.minecraft.world.phys.Vec3;

import java.util.Random;

public class RotationUtil {
    public static float[] calcAngles(Vec3 from, Vec3 to) {
        double dx = to.x - from.x;
        double dy = to.y - from.y;
        double dz = to.z - from.z;
        double dist = Math.sqrt(dx * dx + dz * dz);
        float yaw = (float) (Math.toDegrees(Math.atan2(dz, dx)) - 90.0);
        float pitch = (float) -Math.toDegrees(Math.atan2(dy, dist));
        return new float[]{ yaw, pitch };
    }

    public static float[] toEntity(Entity viewer, Entity target) {
        Vec3 eye = viewer.getEyePosition();
        Vec3 tpos = target.position().add(0, target.getEyeHeight() / 2, 0);
        return calcAngles(eye, tpos);
    }

    public static float[] toPoint(Entity viewer, Vec3 point) {
        return calcAngles(viewer.getEyePosition(), point);
    }

    public static void snapTo(Entity viewer, Entity target) {
        float[] a = toEntity(viewer, target);
        viewer.setYRot(a[0]);
        viewer.setXRot(a[1]);
    }

    public static boolean hasLineOfSight(Entity viewer, Vec3 target) {
        Vec3 eye = viewer.getEyePosition();
        BlockHitResult hit = viewer.level().clip(new ClipContext(
            eye, target, ClipContext.Block.COLLIDER, ClipContext.Fluid.NONE, viewer));
        return hit.getType() == HitResult.Type.MISS;
    }

    public static float wrapDegrees(float angle) {
        angle %= 360.0f;
        if (angle >= 180.0f) angle -= 360.0f;
        if (angle < -180.0f) angle += 360.0f;
        return angle;
    }

    public static float[] stepToward(float[] current, float[] target, float speed) {
        float yawDelta = wrapDegrees(target[0] - current[0]);
        float pitchDelta = target[1] - current[1];
        float yaw = wrapDegrees(current[0] + yawDelta * speed);
        float pitch = current[1] + pitchDelta * speed;
        pitch = Math.max(-90.0f, Math.min(90.0f, pitch));
        return new float[]{ yaw, pitch };
    }

    public static float jitter(Random random, float amount) {
        return (random.nextFloat() * 2.0f - 1.0f) * amount;
    }
}
EOF

# ════════════════════════════════════════════════════════════
# MIXINS
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/mixin/MixinMinecraft.java <<'EOF'
package com.voidwalker.mixin;

import net.fabricmc.api.EnvType;
import net.fabricmc.api.Environment;
import net.minecraft.client.Minecraft;
import org.spongepowered.asm.mixin.Mixin;

@Environment(EnvType.CLIENT)
@Mixin(Minecraft.class)
public class MixinMinecraft {
}
EOF

emit src/client/java/com/voidwalker/mixin/MixinPlayer.java <<'EOF'
package com.voidwalker.mixin;

import net.fabricmc.api.EnvType;
import net.fabricmc.api.Environment;
import net.minecraft.world.entity.player.Player;
import org.spongepowered.asm.mixin.Mixin;

@Environment(EnvType.CLIENT)
@Mixin(Player.class)
public class MixinPlayer {
}
EOF

emit src/client/java/com/voidwalker/mixin/MixinRenderManager.java <<'EOF'
package com.voidwalker.mixin;

import net.fabricmc.api.EnvType;
import net.fabricmc.api.Environment;
import net.minecraft.client.renderer.entity.EntityRenderDispatcher;
import org.spongepowered.asm.mixin.Mixin;

@Environment(EnvType.CLIENT)
@Mixin(EntityRenderDispatcher.class)
public class MixinRenderManager {
}
EOF

emit src/client/java/com/voidwalker/mixin/MixinEntity.java <<'EOF'
package com.voidwalker.mixin;

import com.voidwalker.module.modules.combat.HitBox;
import net.fabricmc.api.EnvType;
import net.fabricmc.api.Environment;
import net.minecraft.client.player.LocalPlayer;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.AABB;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Environment(EnvType.CLIENT)
@Mixin(Entity.class)
public class MixinEntity {
    @Inject(method = "getBoundingBox", at = @At("RETURN"), cancellable = true)
    private void voidwalker$expandHitbox(CallbackInfoReturnable<AABB> cir) {
        Entity self = (Entity) (Object) this;
        if (self instanceof LocalPlayer) return;
        if (!(self instanceof Player)) return;
        float expansion = HitBox.expansion;
        if (expansion <= 0.0f) return;
        cir.setReturnValue(cir.getReturnValue().inflate(expansion));
    }
}
EOF

emit src/client/java/com/voidwalker/mixin/MixinLocalPlayer.java <<'EOF'
package com.voidwalker.mixin;

import com.voidwalker.util.SilentRotations;
import net.fabricmc.api.EnvType;
import net.fabricmc.api.Environment;
import net.minecraft.client.player.LocalPlayer;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Environment(EnvType.CLIENT)
@Mixin(LocalPlayer.class)
public class MixinLocalPlayer {
    @Inject(method = "sendPosition", at = @At("HEAD"))
    private void voidwalker$onSendPositionHead(CallbackInfo ci) {
        if (!SilentRotations.isSet()) return;
        LocalPlayer self = (LocalPlayer) (Object) this;
        SilentRotations.save(self.getYRot(), self.getXRot());
        self.setYRot(SilentRotations.getYaw());
        self.setXRot(SilentRotations.getPitch());
    }

    @Inject(method = "sendPosition", at = @At("RETURN"))
    private void voidwalker$onSendPositionReturn(CallbackInfo ci) {
        if (!SilentRotations.hasSaved()) return;
        LocalPlayer self = (LocalPlayer) (Object) this;
        float[] saved = SilentRotations.restore();
        self.setYRot(saved[0]);
        self.setXRot(saved[1]);
    }
}
EOF

# ════════════════════════════════════════════════════════════
# EVENT SYSTEM
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/event/IEvent.java <<'EOF'
package com.voidwalker.event;

public interface IEvent {
    default boolean isCancelable() { return this instanceof ICancelableEvent; }
}
EOF

emit src/client/java/com/voidwalker/event/ICancelableEvent.java <<'EOF'
package com.voidwalker.event;

public interface ICancelableEvent extends IEvent {
    boolean isCanceled();
    void setCanceled(boolean canceled);
    default boolean fire() { return !isCanceled(); }
}
EOF

emit src/client/java/com/voidwalker/event/Event.java <<'EOF'
package com.voidwalker.event;

public abstract class Event implements ICancelableEvent {
    private boolean canceled;
    @Override public boolean isCanceled() { return canceled; }
    @Override public void setCanceled(boolean canceled) { this.canceled = canceled; }
    public void cancel() { this.canceled = true; }
}
EOF

emit src/client/java/com/voidwalker/event/EventListener.java <<'EOF'
package com.voidwalker.event;

public interface EventListener {
}
EOF

emit src/client/java/com/voidwalker/event/EventPriority.java <<'EOF'
package com.voidwalker.event;

public enum EventPriority {
    LOWEST, LOW, NORMAL, HIGH, HIGHEST
}
EOF

emit src/client/java/com/voidwalker/event/EventHandler.java <<'EOF'
package com.voidwalker.event;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

@Retention(RetentionPolicy.RUNTIME)
@Target(ElementType.METHOD)
public @interface EventHandler {
    EventPriority priority() default EventPriority.NORMAL;
    boolean skipCanceled() default true;
}
EOF

emit src/client/java/com/voidwalker/event/EventHandlerEntry.java <<'EOF'
package com.voidwalker.event;

import java.lang.reflect.Method;

public record EventHandlerEntry(Method method, EventPriority priority, boolean skipCanceled) {
}
EOF

emit src/client/java/com/voidwalker/event/EventListenerRegistration.java <<'EOF'
package com.voidwalker.event;

import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class EventListenerRegistration {
    public record HandlerRef(EventListener listener, EventHandlerEntry handler) {}

    private final EventListener listener;
    private final Map<Class<? extends IEvent>, List<EventHandlerEntry>> handlers = new HashMap<>();

    @SuppressWarnings("unchecked")
    public EventListenerRegistration(EventListener listener) {
        this.listener = listener;
        for (Method method : listener.getClass().getMethods()) {
            EventHandler annotation = method.getAnnotation(EventHandler.class);
            if (annotation == null) continue;
            if (method.getParameterCount() != 1) continue;
            Class<?> param = method.getParameterTypes()[0];
            if (!IEvent.class.isAssignableFrom(param)) continue;
            try {
                method.setAccessible(true);
            } catch (Throwable ignored) {
                continue;
            }
            handlers.computeIfAbsent((Class<? extends IEvent>) param, k -> new ArrayList<>())
                    .add(new EventHandlerEntry(method, annotation.priority(), annotation.skipCanceled()));
        }
    }

    public EventListener getListener() { return listener; }
    public Map<Class<? extends IEvent>, List<EventHandlerEntry>> getHandlers() { return handlers; }
}
EOF

emit src/client/java/com/voidwalker/event/EventBus.java <<'EOF'
package com.voidwalker.event;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.LongAdder;

public final class EventBus {
    public static final EventBus INSTANCE = new EventBus();

    private final Map<Class<? extends IEvent>, List<EventListenerRegistration>> registrationsByEventType
            = new ConcurrentHashMap<>();
    private final Map<EventListener, EventListenerRegistration> registrationsByListener
            = new ConcurrentHashMap<>();
    private final Map<Class<? extends IEvent>, AtomicInteger> listenerCountersByEventType
            = new ConcurrentHashMap<>();
    private final Map<Class<? extends IEvent>, LongAdder> dispatchCount = new ConcurrentHashMap<>();
    private final Map<Class<? extends IEvent>, LongAdder> totalNanos = new ConcurrentHashMap<>();

    private EventBus() {}

    public synchronized void registerListener(EventListener listener) {
        if (listener == null) return;
        if (registrationsByListener.containsKey(listener)) return;
        EventListenerRegistration registration = new EventListenerRegistration(listener);
        registrationsByListener.put(listener, registration);
        for (Map.Entry<Class<? extends IEvent>, List<EventHandlerEntry>> entry
                : registration.getHandlers().entrySet()) {
            registrationsByEventType
                    .computeIfAbsent(entry.getKey(), k -> Collections.synchronizedList(new ArrayList<>()))
                    .add(registration);
            listenerCountersByEventType
                    .computeIfAbsent(entry.getKey(), k -> new AtomicInteger())
                    .incrementAndGet();
        }
    }

    public synchronized void unregisterListener(EventListener listener) {
        if (listener == null) return;
        EventListenerRegistration registration = registrationsByListener.remove(listener);
        if (registration == null) return;
        for (Class<? extends IEvent> type : registration.getHandlers().keySet()) {
            List<EventListenerRegistration> list = registrationsByEventType.get(type);
            if (list != null) list.remove(registration);
            AtomicInteger counter = listenerCountersByEventType.get(type);
            if (counter != null) counter.decrementAndGet();
        }
    }

    public boolean hasListeners(Class<? extends IEvent> type) {
        AtomicInteger counter = listenerCountersByEventType.get(type);
        return counter != null && counter.get() > 0;
    }

    public boolean post(IEvent event) {
        if (event == null) return true;
        Class<? extends IEvent> type = event.getClass();
        List<EventListenerRegistration> registrations = registrationsByEventType.get(type);
        if (registrations == null || registrations.isEmpty()) {
            return !(event instanceof ICancelableEvent cancelable) || !cancelable.isCanceled();
        }

        List<EventListenerRegistration.HandlerRef> calls = new ArrayList<>();
        for (EventListenerRegistration registration : registrations) {
            for (EventHandlerEntry handler : registration.getHandlers().getOrDefault(type, List.of())) {
                calls.add(new EventListenerRegistration.HandlerRef(registration.getListener(), handler));
            }
        }
        calls.sort(Comparator.comparingInt(ref -> ref.handler().priority().ordinal()));

        long start = System.nanoTime();
        for (EventListenerRegistration.HandlerRef call : calls) {
            if (event instanceof ICancelableEvent cancelable
                    && cancelable.isCanceled()
                    && call.handler().skipCanceled()) {
                continue;
            }
            try {
                call.handler().method().invoke(call.listener(), event);
            } catch (Throwable ignored) {}
        }
        long elapsed = System.nanoTime() - start;

        dispatchCount.computeIfAbsent(type, k -> new LongAdder()).increment();
        totalNanos.computeIfAbsent(type, k -> new LongAdder()).add(elapsed);

        return !(event instanceof ICancelableEvent cancelable) || !cancelable.isCanceled();
    }

    public long getDispatchCount(Class<? extends IEvent> type) {
        LongAdder adder = dispatchCount.get(type);
        return adder == null ? 0L : adder.sum();
    }

    public long getTotalNanos(Class<? extends IEvent> type) {
        LongAdder adder = totalNanos.get(type);
        return adder == null ? 0L : adder.sum();
    }
}
EOF

emit src/client/java/com/voidwalker/event/TickEvent.java <<'EOF'
package com.voidwalker.event;

public class TickEvent extends Event {
}
EOF

emit src/client/java/com/voidwalker/event/KeyEvent.java <<'EOF'
package com.voidwalker.event;

public class KeyEvent extends Event {
    private final int key;
    public KeyEvent(int key) { this.key = key; }
    public int getKey() { return key; }
}
EOF

emit src/client/java/com/voidwalker/event/PacketEvent.java <<'EOF'
package com.voidwalker.event;

import net.minecraft.network.protocol.Packet;

public class PacketEvent extends Event {
    private final Packet<?> packet;
    public PacketEvent(Packet<?> packet) { this.packet = packet; }
    public Packet<?> getPacket() { return packet; }
}
EOF

emit src/client/java/com/voidwalker/event/Render3DEvent.java <<'EOF'
package com.voidwalker.event;

public class Render3DEvent extends Event {
    private final float partialTick;
    public Render3DEvent(float partialTick) { this.partialTick = partialTick; }
    public float getPartialTick() { return partialTick; }
}
EOF

emit src/client/java/com/voidwalker/event/Render2DEvent.java <<'EOF'
package com.voidwalker.event;

public class Render2DEvent extends Event {
    private final int width;
    private final int height;
    public Render2DEvent(int width, int height) {
        this.width = width;
        this.height = height;
    }
    public int getWidth() { return width; }
    public int getHeight() { return height; }
}
EOF

# ════════════════════════════════════════════════════════════
# MODULE FRAMEWORK
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/module/Category.java <<'EOF'
package com.voidwalker.module;

public enum Category {
    COMBAT("Combat"),
    MOVEMENT("Movement"),
    RENDER("Render"),
    PLAYER("Player"),
    MISC("Misc");

    public final String display;
    Category(String display) { this.display = display; }
}
EOF

emit src/client/java/com/voidwalker/module/Module.java <<'EOF'
package com.voidwalker.module;

import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonPrimitive;
import net.minecraft.client.Minecraft;

import java.util.ArrayList;
import java.util.List;
import java.util.function.BooleanSupplier;
import java.util.function.Consumer;
import java.util.function.DoubleConsumer;
import java.util.function.DoubleSupplier;
import java.util.function.IntConsumer;
import java.util.function.IntSupplier;

public abstract class Module {
    protected final Minecraft mc = Minecraft.getInstance();
    private final String name;
    private final String description;
    private final Category category;
    private int keybind = 0;
    private boolean enabled;
    private boolean keyPressed;
    private final List<Setting> settings = new ArrayList<>();

    public Module(String name, String description, Category category) {
        this.name = name;
        this.description = description;
        this.category = category;
    }

    public String getName() { return name; }
    public String getDescription() { return description; }
    public Category getCategory() { return category; }
    public int getKeybind() { return keybind; }
    public void setKeybind(int key) { this.keybind = key; }
    public boolean isEnabled() { return enabled; }

    public void toggle() {
        enabled = !enabled;
        if (enabled) onEnable(); else onDisable();
    }

    public void setEnabled(boolean state) {
        if (enabled == state) return;
        enabled = state;
        if (enabled) onEnable(); else onDisable();
    }

    public void checkKeybind() {
        if (keybind == 0) return;
        if (mc.getWindow() == null) return;
        boolean down = com.mojang.blaze3d.platform.InputConstants.isKeyDown(mc.getWindow(), keybind);
        if (down && !keyPressed) toggle();
        keyPressed = down;
    }

    protected <T extends Setting> T add(T setting) {
        settings.add(setting);
        return setting;
    }

    public List<Setting> getSettings() { return settings; }

    protected void onEnable() {}
    protected void onDisable() {}
    public void onTick() {}
    public void onRender2D(int width, int height) {}
    public void onRender3D(float partialTick) {}
    public String getHudInfo() { return ""; }

    public JsonObject serialize() {
        JsonObject out = new JsonObject();
        out.addProperty("enabled", enabled);
        out.addProperty("keybind", keybind);
        JsonObject values = new JsonObject();
        for (Setting setting : settings) {
            values.add(setting.getName(), setting.toJson());
        }
        out.add("settings", values);
        return out;
    }

    public void deserialize(JsonObject in) {
        if (in == null) return;
        if (in.has("keybind")) setKeybind(in.get("keybind").getAsInt());
        if (in.has("settings") && in.get("settings").isJsonObject()) {
            JsonObject values = in.getAsJsonObject("settings");
            for (Setting setting : settings) {
                if (values.has(setting.getName())) {
                    try {
                        setting.fromJson(values.get(setting.getName()));
                    } catch (Throwable ignored) {}
                }
            }
        }
        if (in.has("enabled")) setEnabled(in.get("enabled").getAsBoolean());
    }

    public abstract static class Setting {
        private final String name;
        protected Setting(String name) { this.name = name; }
        public String getName() { return name; }
        public abstract JsonElement toJson();
        public abstract void fromJson(JsonElement element);
    }

    public static final class NumberSetting extends Setting {
        private final double min;
        private final double max;
        private final double step;
        private final DoubleSupplier getter;
        private final DoubleConsumer setter;

        public NumberSetting(String name, double min, double max, double step,
                             DoubleSupplier getter, DoubleConsumer setter) {
            super(name);
            this.min = min;
            this.max = max;
            this.step = step > 0 ? step : 1.0;
            this.getter = getter;
            this.setter = setter;
        }

        public double getMin() { return min; }
        public double getMax() { return max; }
        public double getStep() { return step; }
        public double getValue() { return getter.getAsDouble(); }

        public void setValue(double value) {
            double clamped = Math.max(min, Math.min(max, value));
            double stepped = min + Math.round((clamped - min) / step) * step;
            setter.accept(Math.max(min, Math.min(max, stepped)));
        }

        @Override public JsonElement toJson() { return new JsonPrimitive(getValue()); }

        @Override public void fromJson(JsonElement element) {
            if (element != null && element.isJsonPrimitive()) setValue(element.getAsDouble());
        }
    }

    public static final class BoolSetting extends Setting {
        private final BooleanSupplier getter;
        private final Consumer<Boolean> setter;

        public BoolSetting(String name, BooleanSupplier getter, Consumer<Boolean> setter) {
            super(name);
            this.getter = getter;
            this.setter = setter;
        }

        public boolean getValue() { return getter.getAsBoolean(); }
        public void setValue(boolean value) { setter.accept(value); }
        public void toggle() { setter.accept(!getter.getAsBoolean()); }

        @Override public JsonElement toJson() { return new JsonPrimitive(getValue()); }

        @Override public void fromJson(JsonElement element) {
            if (element != null && element.isJsonPrimitive()) setValue(element.getAsBoolean());
        }
    }

    public static final class ModeSetting extends Setting {
        private final List<String> modes;
        private final IntSupplier getter;
        private final IntConsumer setter;

        public ModeSetting(String name, List<String> modes, IntSupplier getter, IntConsumer setter) {
            super(name);
            this.modes = modes;
            this.getter = getter;
            this.setter = setter;
        }

        public int getIndex() {
            if (modes.isEmpty()) return 0;
            return Math.max(0, Math.min(modes.size() - 1, getter.getAsInt()));
        }

        public String getMode() { return modes.isEmpty() ? "" : modes.get(getIndex()); }
        public List<String> getModes() { return modes; }

        public void cycle() {
            if (modes.isEmpty()) return;
            setter.accept((getIndex() + 1) % modes.size());
        }

        public void setIndex(int index) {
            if (modes.isEmpty()) return;
            setter.accept(Math.floorMod(index, modes.size()));
        }

        @Override public JsonElement toJson() { return new JsonPrimitive(getMode()); }

        @Override public void fromJson(JsonElement element) {
            if (element != null && element.isJsonPrimitive()) {
                int index = modes.indexOf(element.getAsString());
                if (index >= 0) setIndex(index);
            }
        }
    }
}
EOF

emit src/client/java/com/voidwalker/module/ConfigManager.java <<'EOF'
package com.voidwalker.module;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import net.fabricmc.loader.api.FabricLoader;

import java.nio.file.Files;
import java.nio.file.Path;

public final class ConfigManager {
    private static final Gson GSON = new GsonBuilder().setPrettyPrinting().create();

    private ConfigManager() {}

    private static Path path() {
        return FabricLoader.getInstance().getConfigDir().resolve("voidwalker.json");
    }

    public static void save(ModuleManager manager) {
        try {
            JsonObject root = new JsonObject();
            root.addProperty("version", "1.0.0");
            JsonObject modules = new JsonObject();
            for (Module module : manager.getModules()) {
                modules.add(module.getName(), module.serialize());
            }
            root.add("modules", modules);
            Files.writeString(path(), GSON.toJson(root));
        } catch (Throwable ignored) {}
    }

    public static void load(ModuleManager manager) {
        try {
            Path file = path();
            if (!Files.exists(file)) return;
            JsonObject root = JsonParser.parseString(Files.readString(file)).getAsJsonObject();
            if (!root.has("modules")) return;
            JsonObject modules = root.getAsJsonObject("modules");
            for (Module module : manager.getModules()) {
                if (modules.has(module.getName())) {
                    try {
                        module.deserialize(modules.getAsJsonObject(module.getName()));
                    } catch (Throwable ignored) {}
                }
            }
        } catch (Throwable ignored) {}
    }
}
EOF

emit src/client/java/com/voidwalker/module/ModuleManager.java <<'EOF'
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
EOF

# ════════════════════════════════════════════════════════════
# COMBAT — 15 modules (settings registered in constructor)
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/module/modules/combat/KillAura.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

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

    public KillAura() {
        super("KillAura", "Attacks nearby players with silent rotations", Category.COMBAT);
        add(new NumberSetting("Range", 2.0, 6.0, 0.1, () -> range, v -> range = clamp(v, 2.0, 6.0)));
        add(new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)));
        add(new NumberSetting("Hit chance %", 0, 100, 5, () -> hitChance, v -> hitChance = clamp(v, 0, 100)));
        add(new BoolSetting("Silent rotations", () -> silent, v -> silent = v));
        add(new BoolSetting("Visible check", () -> visibleCheck, v -> visibleCheck = v));
        add(new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v));
        add(new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)));
        add(new NumberSetting("Aim jitter", 0.0, 5.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 5)));
    }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (attackCooldown > 0) attackCooldown--;

        if (weaponOnly) {
            var hand = mc.player.getMainHandItem();
            if (!hand.is(ItemTags.SWORDS) && !hand.is(ItemTags.AXES)) { aimRot = null; return; }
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

import java.util.Locale;
import java.util.Random;

public class Velocity extends Module {
    private double horizontal = 15.0;
    private double vertical = 100.0;
    private double chance = 100.0;
    private boolean onlyOnGround = false;
    private final Random random = new Random();

    public Velocity() {
        super("Velocity", "Reduces knockback (client-side, silent)", Category.COMBAT);
        add(new NumberSetting("Horizontal %", 0, 100, 5, () -> horizontal, v -> horizontal = clamp(v, 0, 100)));
        add(new NumberSetting("Vertical %", 0, 100, 5, () -> vertical, v -> vertical = clamp(v, 0, 100)));
        add(new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)));
        add(new BoolSetting("Only on ground", () -> onlyOnGround, v -> onlyOnGround = v));
    }

    @Override public void onTick() {
        if (mc.player == null) return;
        if (mc.player.hurtTime <= 0) return;
        if (onlyOnGround && !mc.player.onGround()) return;
        if (random.nextDouble() * 100.0 > chance) return;
        var m = mc.player.getDeltaMovement();
        mc.player.setDeltaMovement(m.x * (horizontal / 100.0), m.y * (vertical / 100.0), m.z * (horizontal / 100.0));
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.0f%%", 100.0 - horizontal); }
    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Reach.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.ai.attributes.AttributeInstance;
import net.minecraft.world.entity.ai.attributes.Attributes;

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

    public Reach() {
        super("Reach", "Adjusts local interaction range attributes", Category.COMBAT);
        add(new NumberSetting("Entity range", 3.0, 4.0, 0.1, () -> entityRange,
            v -> { entityRange = clamp(v, 3.0, 4.0); if (isEnabled()) apply(); }));
        add(new NumberSetting("Block range", 4.5, 5.5, 0.1, () -> blockRange,
            v -> { blockRange = clamp(v, 4.5, 5.5); if (isEnabled()) apply(); }));
    }

    @Override protected void onEnable() { apply(); }
    @Override protected void onDisable() { restore(); }
    @Override public void onTick() { apply(); }

    private void apply() {
        if (mc.player == null) return;
        AttributeInstance entity = mc.player.getAttribute(Attributes.ENTITY_INTERACTION_RANGE);
        if (entity != null) {
            if (entity != entityAttr) { entityAttr = entity; entityOriginal = entity.getBaseValue(); }
            entity.setBaseValue(entityRange);
            entityApplied = entityRange;
        }
        AttributeInstance block = mc.player.getAttribute(Attributes.BLOCK_INTERACTION_RANGE);
        if (block != null) {
            if (block != blockAttr) { blockAttr = block; blockOriginal = block.getBaseValue(); }
            block.setBaseValue(blockRange);
            blockApplied = blockRange;
        }
    }

    private void restore() {
        if (entityAttr != null && Double.compare(entityAttr.getBaseValue(), entityApplied) == 0) entityAttr.setBaseValue(entityOriginal);
        if (blockAttr != null && Double.compare(blockAttr.getBaseValue(), blockApplied) == 0) blockAttr.setBaseValue(blockOriginal);
        entityAttr = null; blockAttr = null;
    }

    @Override public String getHudInfo() { return String.format(Locale.ROOT, "%.1f", entityRange); }
    private static double clamp(double v, double min, double max) { return Math.max(min, Math.min(max, v)); }
}
EOF

emit src/client/java/com/voidwalker/module/modules/combat/Criticals.java <<'EOF'
package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.world.entity.player.Player;

import java.util.Locale;
import java.util.Random;

public class Criticals extends Module {
    private double chance = 60.0;
    private double radius = 4.0;
    private boolean requireTarget = true;
    private int cooldown = 0;
    private final Random random = new Random();

    public Criticals() {
        super("Criticals", "Jump crits when a target is close (visible)", Category.COMBAT);
        add(new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)));
        add(new NumberSetting("Radius", 2.0, 6.0, 0.5, () -> radius, v -> radius = clamp(v, 2.0, 6.0)));
        add(new BoolSetting("Require target", () -> requireTarget, v -> requireTarget = v));
    }

    @Override public void onTick() {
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
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.EntityHitResult;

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

    public TriggerBot() {
        super("TriggerBot", "Attacks the entity under the crosshair", Category.COMBAT);
        add(new NumberSetting("Reaction delay", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10)));
        add(new NumberSetting("Chance %", 0, 100, 5, () -> chance, v -> chance = clamp(v, 0, 100)));
        add(new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)));
        add(new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v));
        add(new BoolSetting("Players only", () -> playersOnly, v -> playersOnly = v));
    }

    @Override public void onTick() {
        if (mc.player == null) return;
        if (attackCooldown > 0) attackCooldown--;
        if (!(mc.hitResult instanceof EntityHitResult ehr)) { lastTarget = null; reaction = 0; return; }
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

    public AutoCrystal() {
        super("AutoCrystal", "Detonates nearby crystals (silent rotation)", Category.COMBAT);
        add(new NumberSetting("Range", 3.0, 12.0, 0.5, () -> range, v -> range = clamp(v, 3.0, 12.0)));
        add(new NumberSetting("Delay ticks", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10)));
        add(new BoolSetting("Silent rotations", () -> silent, v -> silent = v));
        add(new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)));
        add(new NumberSetting("Aim jitter", 0.0, 4.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0.0, 4.0)));
    }

    @Override public void onTick() {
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
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.Items;

import java.util.Random;

public class AutoTotem extends Module {
    private int minDelay = 3;
    private int maxDelay = 8;
    private boolean onlyWhenNoScreen = true;
    private boolean requireDamage = false;
    private int cooldown = 0;
    private final Random random = new Random();

    public AutoTotem() {
        super("AutoTotem", "Keeps a totem in the offhand", Category.COMBAT);
        add(new NumberSetting("Min delay", 1, 10, 1, () -> minDelay, v -> minDelay = (int) clamp(v, 1, 20)));
        add(new NumberSetting("Max delay", 1, 20, 1, () -> maxDelay, v -> maxDelay = (int) clamp(v, minDelay, 40)));
        add(new BoolSetting("Only when no GUI", () -> onlyWhenNoScreen, v -> onlyWhenNoScreen = v));
        add(new BoolSetting("Only when hurt", () -> requireDamage, v -> requireDamage = v));
    }

    @Override public void onTick() {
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
            mc.player.inventoryMenu.containerId, containerSlot, 40, ClickType.SWAP, mc.player);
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
import net.minecraft.world.entity.player.Player;

import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

public class AntiBot extends Module {
    private boolean filterEmptyName = true;
    private boolean filterNullUuid = true;
    private boolean filterDeadAlive = true;
    private final Set<UUID> bots = new HashSet<>();

    public AntiBot() {
        super("AntiBot", "Filters likely bots from targeting", Category.COMBAT);
        add(new BoolSetting("Empty name", () -> filterEmptyName, v -> filterEmptyName = v));
        add(new BoolSetting("Missing UUID", () -> filterNullUuid, v -> filterNullUuid = v));
        add(new BoolSetting("Dead but alive", () -> filterDeadAlive, v -> filterDeadAlive = v));
    }

    @Override public void onTick() {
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

import java.util.Locale;

public class HitBox extends Module {
    public static volatile float expansion = 0.0f;
    private double amount = 0.1;

    public HitBox() {
        super("HitBox", "Expands player hitboxes client-side", Category.COMBAT);
        add(new NumberSetting("Expansion", 0.0, 0.5, 0.05, () -> amount, v -> {
            amount = clamp(v, 0.0, 0.5);
            if (isEnabled()) expansion = (float) amount;
        }));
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
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.Vec3;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

public class Backtrack extends Module {
    private final Map<UUID, Deque<Vec3>> history = new HashMap<>();
    private int maxTicks = 12;
    private double maxDistance = 32.0;

    public Backtrack() {
        super("Backtrack", "Position history for lag shots", Category.COMBAT);
        add(new NumberSetting("History ticks", 1, 40, 1, () -> maxTicks, v -> maxTicks = (int) clamp(v, 1, 40)));
        add(new NumberSetting("Max distance", 8, 64, 4, () -> maxDistance, v -> maxDistance = clamp(v, 8, 64)));
    }

    @Override public void onTick() {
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
import com.voidwalker.util.RotationUtil;
import com.voidwalker.util.SilentRotations;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.BowItem;
import net.minecraft.world.phys.Vec3;

import java.util.Locale;
import java.util.Random;

public class BowAimbot extends Module {
    private double range = 32.0;
    private double rotationSpeed = 0.6;
    private double jitter = 1.0;
    private boolean silent = true;
    private float[] aimRot = null;
    private final Random random = new Random();

    public BowAimbot() {
        super("BowAimbot", "Aims the bow at the nearest target", Category.COMBAT);
        add(new NumberSetting("Target range", 5, 64, 1, () -> range, v -> range = clamp(v, 5, 64)));
        add(new BoolSetting("Silent rotations", () -> silent, v -> silent = v));
        add(new NumberSetting("Rotation speed", 0.2, 1.0, 0.05, () -> rotationSpeed, v -> rotationSpeed = clamp(v, 0.2, 1.0)));
        add(new NumberSetting("Aim jitter", 0.0, 4.0, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 4)));
    }

    @Override public void onTick() {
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
import net.minecraft.core.component.DataComponents;
import net.minecraft.world.inventory.ClickType;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.equipment.Equippable;

import java.util.Random;

public class AutoArmor extends Module {
    private int delayTicks = 3;
    private boolean onlyWhenNoScreen = true;
    private int cooldown = 0;
    private final Random random = new Random();

    public AutoArmor() {
        super("AutoArmor", "Equips the best armor from the inventory", Category.COMBAT);
        add(new NumberSetting("Delay ticks", 1, 20, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 1, 20)));
        add(new BoolSetting("Only when no GUI", () -> onlyWhenNoScreen, v -> onlyWhenNoScreen = v));
    }

    @Override public void onTick() {
        if (mc.player == null || mc.gameMode == null) return;
        if (cooldown > 0) { cooldown--; return; }
        if (onlyWhenNoScreen && mc.screen != null) return;
        int size = mc.player.getInventory().getContainerSize();
        for (int inv = 0; inv < size; inv++) {
            ItemStack stack = mc.player.getInventory().getItem(inv);
            Equippable equippable = stack.get(DataComponents.EQUIPPABLE);
            if (equippable == null) continue;
            int targetSlot = switch (equippable.slot()) {
                case HEAD -> 5; case CHEST -> 6; case LEGS -> 7; case FEET -> 8; default -> -1;
            };
            if (targetSlot < 0) continue;
            ItemStack current = mc.player.getItemBySlot(equippable.slot());
            boolean better;
            if (current.isEmpty()) better = true;
            else {
                int newRemaining = stack.getMaxDamage() - stack.getDamageValue();
                int oldRemaining = current.getMaxDamage() - current.getDamageValue();
                better = stack.getMaxDamage() == 0 || newRemaining > oldRemaining + 5;
            }
            if (!better) continue;
            int containerSlot = inv < 9 ? inv + 36 : inv;
            mc.gameMode.handleInventoryMouseClick(
                mc.player.inventoryMenu.containerId, containerSlot, targetSlot,
                ClickType.SWAP, mc.player);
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
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;

import java.util.Random;

public class AutoWeapon extends Module {
    private double targetRange = 5.0;
    private int delayTicks = 2;
    private int cooldown = 0;
    private final Random random = new Random();

    public AutoWeapon() {
        super("AutoWeapon", "Switches to the best melee weapon in the hotbar", Category.COMBAT);
        add(new NumberSetting("Target range", 2.0, 8.0, 0.5, () -> targetRange, v -> targetRange = clamp(v, 2.0, 8.0)));
        add(new NumberSetting("Delay ticks", 0, 10, 1, () -> delayTicks, v -> delayTicks = (int) clamp(v, 0, 10)));
    }

    @Override public void onTick() {
        if (mc.player == null || mc.level == null) return;
        if (cooldown > 0) { cooldown--; return; }
        boolean targetNear = false;
        for (Player player : mc.level.players()) {
            if (player != mc.player && player.isAlive()
                    && player.distanceToSqr(mc.player) <= targetRange * targetRange) {
                targetNear = true; break;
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
import net.minecraft.tags.ItemTags;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.phys.EntityHitResult;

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

    public AutoClicker() {
        super("AutoClicker", "Clicks at a human-like CPS while on a target", Category.COMBAT);
        add(new NumberSetting("CPS", 1, 20, 1, () -> cps, v -> cps = clamp(v, 1, 20)));
        add(new NumberSetting("CPS jitter", 0, 5, 0.5, () -> jitter, v -> jitter = clamp(v, 0, 5)));
        add(new BoolSetting("Randomize", () -> randomize, v -> randomize = v));
        add(new BoolSetting("Weapon only", () -> weaponOnly, v -> weaponOnly = v));
        add(new BoolSetting("Require target", () -> requireTarget, v -> requireTarget = v));
    }

    @Override public void onTick() {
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
import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.item.Items;
import net.minecraft.world.phys.BlockHitResult;

public class Surround extends Module {
    private int placeDelay = 2;
    private boolean onlyStandingStill = true;
    private int cooldown = 0;

    public Surround() {
        super("Surround", "Places an obsidian ring around the player", Category.COMBAT);
        add(new NumberSetting("Place delay", 1, 10, 1, () -> placeDelay, v -> placeDelay = (int) clamp(v, 1, 10)));
        add(new BoolSetting("Standing still", () -> onlyStandingStill, v -> onlyStandingStill = v));
    }

    @Override public void onTick() {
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

# ════════════════════════════════════════════════════════════
# GUI — Vape V4-style ClickGUI + Vape-style arraylist HUD
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/gui/ClickGUI.java <<'EOF'
package com.voidwalker.gui;

import com.voidwalker.VoidwalkerClient;
import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import com.voidwalker.module.Module.BoolSetting;
import com.voidwalker.module.Module.ModeSetting;
import com.voidwalker.module.Module.NumberSetting;
import com.voidwalker.module.Module.Setting;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.input.MouseButtonEvent;
import net.minecraft.network.chat.Component;
import net.minecraft.network.chat.FontDescription;
import net.minecraft.resources.Identifier;
import org.lwjgl.glfw.GLFW;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Vape V4-style ClickGUI — "Central" layout.
 * Structure mirrors the recovered gg.vape.ui.click main frame:
 *   left category rail / search+profile header / module rows with
 *   animated switches / inline expanding settings / delayed tooltip.
 * Palette taken from the recovered ThemeColors table (accent rgb 6,161,126).
 */
public class ClickGUI extends Screen {
    // ── palette ──────────────────────────────────────────────
    private static final int ACCENT         = 0xFF06A17E;
    private static final int ACCENT_DARK    = 0xFF058669;
    private static final int BG             = 0xF2181718;
    private static final int SURFACE_HEADER = 0xFF252426;
    private static final int SURFACE_INSET  = 0xFF1F1E1F;
    private static final int SURFACE_BORDER = 0xFF2E2D2F;
    private static final int TEXT_PRIMARY   = 0xFFD1D1D1;
    private static final int TEXT_SECONDARY = 0xFFA3A3A3;
    private static final int TEXT_DIM       = 0xFF7A7A7A;

    // ── geometry ─────────────────────────────────────────────
    private static final int PANEL_W   = 432;
    private static final int PANEL_H   = 300;
    private static final int SIDEBAR_W = 96;
    private static final int HEADER_H  = 36;
    private static final int ROW_H     = 22;
    private static final int SETTING_H = 22;
    private static final int SLIDER_H  = 28;
    private static final int PAD       = 8;

    private static final boolean CUSTOM_FONT = false;
    private static final Identifier GUI_FONT = Identifier.fromNamespaceAndPath("voidwalker", "default");

    // ── state ────────────────────────────────────────────────
    private Category category = Category.COMBAT;
    private final Map<Module, Float> toggleAnim = new HashMap<>();
    private final Map<Module, Float> expandAnim = new HashMap<>();
    private Module expanded = null;

    private double scroll = 0;
    private double scrollTarget = 0;

    private NumberSetting sliderDrag = null;
    private int sliderTrackX = -1;
    private int sliderTrackW = 0;

    private Module hovered = null;
    private Module pendingHover = null;
    private long hoverStart = 0;

    private long lastFrame = System.nanoTime();
    private float openProgress = 0f;
    private float pageProgress = 0f;

    public ClickGUI() {
        super(Component.literal("Voidwalker"));
    }

    @Override
    protected void init() {
        super.init();
        lastFrame = System.nanoTime();
        openProgress = 0f;
        pageProgress = 0f;
        sliderDrag = null;
        hovered = null;
        pendingHover = null;
    }

    // ── geometry helpers ─────────────────────────────────────
    private int panelX() { return (this.width - PANEL_W) / 2; }
    private int panelY() { return Math.max(12, (this.height - PANEL_H) / 2 - 8); }
    private int listX()   { return panelX() + SIDEBAR_W + 2; }
    private int listY()   { return panelY() + HEADER_H; }
    private int listW()   { return PANEL_W - SIDEBAR_W - 3; }
    private int listH()   { return PANEL_H - HEADER_H - 8; }

    // ── render ───────────────────────────────────────────────
    @Override
    public void render(GuiGraphics g, int mouseX, int mouseY, float partial) {
        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        openProgress = approach(openProgress, 1f, dt * 6f);
        pageProgress = approach(pageProgress, 1f, dt * 12f);

        // backdrop — Vape dims + blurs; we dim.
        g.fill(0, 0, this.width, this.height, 0x99000000);

        int px = panelX();
        int py = panelY();

        // shadow
        roundRect(g, px - 3, py - 1, PANEL_W + 6, PANEL_H + 10, 12, 0x33000000);
        roundRect(g, px - 1, py + 1, PANEL_W + 2, PANEL_H + 4, 11, 0x40000000);

        // panel body + border
        bordered(g, px, py, PANEL_W, PANEL_H, 10, BG, SURFACE_BORDER);

        // sidebar (rounded left, square right)
        roundRect(g, px, py, SIDEBAR_W, PANEL_H, 10, SURFACE_HEADER);
        g.fill(px + SIDEBAR_W - 10, py, px + SIDEBAR_W, py + PANEL_H, SURFACE_HEADER);
        g.fill(px + SIDEBAR_W, py, px + SIDEBAR_W + 1, py + PANEL_H, SURFACE_BORDER);

        renderSidebar(g, px, py, mouseX, mouseY);
        renderMain(g, px, py, mouseX, mouseY, dt);
        renderTooltip(g, mouseX, mouseY);
        pollSlider(mouseX);

        super.render(g, mouseX, mouseY, partial);
    }

    private void renderSidebar(GuiGraphics g, int px, int py, int mx, int my) {
        drawText(g, "voidwalker", px + 12, py + 12, ACCENT, true);

        int y = py + 34;
        for (Category cat : Category.values()) {
            boolean active = cat == category;
            boolean hover = mx >= px + 4 && mx <= px + SIDEBAR_W - 4 && my >= y && my <= y + 22;

            if (active) {
                roundRect(g, px + 4, y, SIDEBAR_W - 8, 22, 4, 0x1A06A17E);
                roundRect(g, px + 4, y + 4, 2, 14, 1, ACCENT);
            } else if (hover) {
                roundRect(g, px + 4, y, SIDEBAR_W - 8, 22, 4, 0x18FFFFFF);
            }

            int color = active ? TEXT_PRIMARY : TEXT_SECONDARY;
            drawText(g, cat.display, px + 14, y + 7, color, active);
            y += 23;
        }

        drawText(g, "v1.0.0", px + 12, py + PANEL_H - 14, TEXT_DIM, false);
    }

    private void renderMain(GuiGraphics g, int px, int py, int mx, int my, float dt) {
        int x = px + SIDEBAR_W + 2;

        // header: search field + profile chip
        int searchW = PANEL_W - SIDEBAR_W - 2 - 64 - 20;
        roundRect(g, x + 10, py + 9, searchW, 18, 4, SURFACE_INSET);
        drawText(g, "Search...", x + 16, py + 14, TEXT_DIM, false);

        int chipW = 52;
        roundRect(g, x + PANEL_W - SIDEBAR_W - 2 - chipW - 10, py + 9, chipW, 18, 4, SURFACE_INSET);
        drawText(g, "default", x + PANEL_W - SIDEBAR_W - 2 - chipW, py + 14, TEXT_SECONDARY, false);

        // list
        int lx = listX(), ly = listY(), lw = listW(), lh = listH();
        List<Module> mods = new ArrayList<>(VoidwalkerClient.moduleManager.getByCategory(category));
        mods.sort(Comparator.comparing(Module::getName, String.CASE_INSENSITIVE_ORDER));

        double contentH = PAD;
        for (Module m : mods) contentH += ROW_H + extraHeight(m);
        contentH += PAD;
        scrollTarget = clamp(scrollTarget, 0, Math.max(0, contentH - lh));
        scroll = approach(scroll, scrollTarget, dt * 14f);

        pendingHover = null;

        g.enableScissor(lx, ly, lx + lw, ly + lh);
        double curY = ly + PAD - scroll;
        for (Module m : mods) {
            curY = drawModuleRow(g, m, lx, curY, lw, mx, my, dt);
        }
        g.disableScissor();

        if (pendingHover != hovered) {
            hovered = pendingHover;
            hoverStart = System.nanoTime();
        }

        // scrollbar
        if (contentH > lh) {
            int barX = lx + lw - 4;
            int barH = Math.max(16, (int) (lh * (lh / contentH)));
            int barY = ly + (int) ((lh - barH) * (scroll / Math.max(1.0, contentH - lh)));
            roundRect(g, barX, barY, 2, barH, 1, 0x66FFFFFF);
        }
    }

    private double drawModuleRow(GuiGraphics g, Module m, int x, double y, int w,
                                 int mx, int my, float dt) {
        boolean hover = mx >= x && mx <= x + w && my >= y && my <= y + ROW_H
                && my >= listY() && my <= listY() + listH();

        float ta = approach(toggleAnim.getOrDefault(m, m.isEnabled() ? 1f : 0f),
                m.isEnabled() ? 1f : 0f, dt * 12f);
        toggleAnim.put(m, ta);
        float ea = approach(expandAnim.getOrDefault(m, m == expanded ? 1f : 0f),
                m == expanded ? 1f : 0f, dt * 14f);
        expandAnim.put(m, ea);

        if (hover) pendingHover = m;

        if (hover) roundRect(g, x + 4, (int) y, w - 8, ROW_H - 2, 4, 0x14FFFFFF);

        drawText(g, m == expanded ? "v" : ">", x + 8, (int) y + 7, TEXT_DIM, false);
        drawText(g, m.getName(), x + 18, (int) y + 7,
                m.isEnabled() ? TEXT_PRIMARY : TEXT_SECONDARY, m.isEnabled());
        drawSwitch(g, x + w - 30, (int) y + 7, ta);

        double nextY = y + ROW_H;

        if (ea > 0.01f) {
            double total = settingsHeight(m);
            int shown = (int) (total * ea);
            if (shown > 1) {
                int sx = x + 12, sw = w - 12;
                g.enableScissor(x, (int) nextY, x + w, (int) nextY + shown);
                int sy = (int) nextY;
                for (Setting s : m.getSettings()) {
                    sy = drawSetting(g, s, sx, sy, sw, mx, my, ea);
                }
                g.disableScissor();
            }
            nextY += total * ea;
        }
        return nextY;
    }

    private int drawSetting(GuiGraphics g, Setting s, int x, int y, int w,
                            int mx, int my, float alpha) {
        boolean number = s instanceof NumberSetting;
        int h = number ? SLIDER_H : SETTING_H;
        boolean hover = mx >= x && mx <= x + w && my >= y && my <= y + h - 2;

        if (hover) roundRect(g, x, y, w, h - 2, 4, 0x10FFFFFF);

        if (s instanceof NumberSetting ns) {
            String val = ns.getStep() < 1.0
                    ? String.format(Locale.ROOT, "%.1f", ns.getValue())
                    : String.format(Locale.ROOT, "%.0f", ns.getValue());
            drawText(g, ns.getName(), x + 4, y + 4, TEXT_SECONDARY, false);
            drawText(g, val, x + w - 4 - this.font.width(val), y + 4, ACCENT, false);

            int tx = x + 4, tw = w - 8, ty = y + 19;
            roundRect(g, tx, ty, tw, 3, 1, 0xFF2A292B);
            double p = (ns.getValue() - ns.getMin()) / Math.max(1e-9, ns.getMax() - ns.getMin());
            p = clamp(p, 0, 1);
            int fill = (int) (tw * p);
            if (fill > 0) roundRect(g, tx, ty, fill, 3, 1, ACCENT);
            int knobX = tx + fill - 3;
            roundRect(g, knobX, ty - 2, 6, 7, 3, TEXT_PRIMARY);
        } else if (s instanceof BoolSetting bs) {
            drawText(g, bs.getName(), x + 4, y + 6, TEXT_SECONDARY, false);
            drawSwitch(g, x + w - 30, y + 6, bs.getValue() ? 1f : 0f);
        } else if (s instanceof ModeSetting ms) {
            drawText(g, ms.getName(), x + 4, y + 6, TEXT_SECONDARY, false);
            String val = ms.getMode();
            drawText(g, val, x + w - 4 - this.font.width(val), y + 6, ACCENT, false);
        }
        return y + h;
    }

    private void drawSwitch(GuiGraphics g, int x, int y, float t) {
        roundRect(g, x, y, 22, 10, 5, 0xFF2A292B);
        int knobX = x + 1 + (int) Math.round(12 * clamp(t, 0, 1));
        int knob = t > 0.5f ? ACCENT : TEXT_SECONDARY;
        roundRect(g, knobX, y + 1, 8, 8, 4, knob);
    }

    private int settingsHeight(Module m) {
        int total = 0;
        for (Setting s : m.getSettings()) total += (s instanceof NumberSetting) ? SLIDER_H : SETTING_H;
        return total;
    }

    private double extraHeight(Module m) {
        float ea = expandAnim.getOrDefault(m, m == expanded ? 1f : 0f);
        return settingsHeight(m) * ea;
    }

    // ── tooltip (delayed, Vape-style) ────────────────────────
    private void renderTooltip(GuiGraphics g, int mx, int my) {
        if (hovered == null) return;
        if (System.nanoTime() - hoverStart < 800_000_000L) return;
        String desc = hovered.getDescription();
        if (desc == null || desc.isEmpty()) return;

        List<String> lines = wrap(desc, 150);
        int w = 0;
        for (String l : lines) w = Math.max(w, this.font.width(l));
        w += 12;
        int h = lines.size() * 10 + 10;
        int tx = Math.min(mx + 12, this.width - w - 4);
        int ty = Math.min(my + 12, this.height - h - 4);

        bordered(g, tx, ty, w, h, 5, 0xF21F1E1F, SURFACE_BORDER);
        int ly = ty + 6;
        for (String l : lines) {
            drawText(g, l, tx + 6, ly, TEXT_PRIMARY, false);
            ly += 10;
        }
    }

    private List<String> wrap(String text, int maxWidth) {
        List<String> out = new ArrayList<>();
        StringBuilder cur = new StringBuilder();
        for (String word : text.split(" ")) {
            String test = cur.length() == 0 ? word : cur + " " + word;
            if (this.font.width(test) > maxWidth && cur.length() > 0) {
                out.add(cur.toString());
                cur = new StringBuilder(word);
            } else {
                cur = new StringBuilder(test);
            }
        }
        if (cur.length() > 0) out.add(cur.toString());
        return out;
    }

    // ── input ────────────────────────────────────────────────
    @Override
    public boolean mouseClicked(MouseButtonEvent event, boolean doubled) {
        handleClick((int) event.x(), (int) event.y(), event.button());
        return true;
    }

    private void handleClick(int mx, int my, int button) {
        int px = panelX(), py = panelY();
        if (mx < px || mx > px + PANEL_W || my < py || my > py + PANEL_H) return;

        // sidebar
        if (mx <= px + SIDEBAR_W) {
            int y = py + 34;
            for (Category cat : Category.values()) {
                if (my >= y && my <= y + 22) {
                    if (category != cat) {
                        category = cat;
                        pageProgress = 0f;
                        scroll = 0;
                        scrollTarget = 0;
                        expanded = null;
                    }
                    return;
                }
                y += 23;
            }
            return;
        }

        // list
        int lx = listX(), ly = listY(), lw = listW(), lh = listH();
        if (mx < lx || mx > lx + lw || my < ly || my > ly + lh) return;

        List<Module> mods = new ArrayList<>(VoidwalkerClient.moduleManager.getByCategory(category));
        mods.sort(Comparator.comparing(Module::getName, String.CASE_INSENSITIVE_ORDER));

        double curY = ly + PAD - scroll;
        for (Module m : mods) {
            if (my >= curY && my <= curY + ROW_H) {
                boolean chevron = mx < lx + 16;
                if (chevron || button == 1) {
                    expanded = (expanded == m) ? null : m;
                } else if (button == 0) {
                    m.toggle();
                }
                return;
            }
            curY += ROW_H;

            if (m == expanded || expandAnim.getOrDefault(m, 0f) > 0.01f) {
                int sx = lx + 12, sw = lw - 12;
                int sy = (int) curY;
                for (Setting s : m.getSettings()) {
                    int h = (s instanceof NumberSetting) ? SLIDER_H : SETTING_H;
                    if (my >= sy && my <= sy + h - 2) {
                        if (s instanceof NumberSetting ns && button == 0) {
                            int tx = sx + 4, tw = sw - 8;
                            double p = clamp((mx - tx) / (double) tw, 0, 1);
                            ns.setValue(ns.getMin() + p * (ns.getMax() - ns.getMin()));
                            sliderDrag = ns;
                            sliderTrackX = tx;
                            sliderTrackW = tw;
                        } else if (s instanceof BoolSetting bs && button == 0) {
                            bs.toggle();
                        } else if (s instanceof ModeSetting ms && button == 0) {
                            ms.cycle();
                        }
                        return;
                    }
                    sy += h;
                }
                curY += settingsHeight(m) * expandAnim.getOrDefault(m, 0f);
            }
        }
    }

    private void pollSlider(int mouseX) {
        if (sliderDrag == null) return;
        long win = Minecraft.getInstance().getWindow().getWindow();
        boolean down = GLFW.glfwGetMouseButton(win, GLFW.GLFW_MOUSE_BUTTON_LEFT) == GLFW.GLFW_PRESS;
        if (down && sliderTrackW > 0) {
            double p = clamp((mouseX - sliderTrackX) / (double) sliderTrackW, 0, 1);
            sliderDrag.setValue(sliderDrag.getMin() + p * (sliderDrag.getMax() - sliderDrag.getMin()));
        } else {
            sliderDrag = null;
            sliderTrackX = -1;
            sliderTrackW = 0;
        }
    }

    @Override
    public boolean mouseScrolled(double mouseX, double mouseY, double scrollX, double scrollY) {
        int lx = listX(), ly = listY(), lw = listW(), lh = listH();
        if (mouseX >= lx && mouseX <= lx + lw && mouseY >= ly && mouseY <= ly + lh) {
            scrollTarget -= scrollY * 24;
            return true;
        }
        return false;
    }

    @Override
    public boolean isPauseScreen() { return false; }

    // ── drawing helpers ──────────────────────────────────────
    private void drawText(GuiGraphics g, String text, int x, int y, int color, boolean shadow) {
        if (CUSTOM_FONT) {
            Component styled = Component.literal(text).withStyle(style ->
                style.withFont(new FontDescription.Resource(GUI_FONT)));
            g.drawString(this.font, styled, x, y, color, shadow);
        } else {
            g.drawString(this.font, text, x, y, color, shadow);
        }
    }

    private static void roundRect(GuiGraphics g, int x, int y, int w, int h, int r, int color) {
        if (w <= 0 || h <= 0) return;
        r = Math.min(r, Math.min(w, h) / 2);
        if (r <= 0) { g.fill(x, y, x + w, y + h, color); return; }
        for (int i = 0; i < r; i++) {
            double dy = r - i - 0.5;
            int inset = (int) Math.round(r - Math.sqrt(Math.max(0, r * r - dy * dy)));
            g.fill(x + inset, y + i, x + w - inset, y + i + 1, color);
            g.fill(x + inset, y + h - i - 1, x + w - inset, y + h - i, color);
        }
        g.fill(x, y + r, x + w, y + h - r, color);
    }

    private static void bordered(GuiGraphics g, int x, int y, int w, int h, int r, int fill, int border) {
        roundRect(g, x, y, w, h, r, border);
        roundRect(g, x + 1, y + 1, w - 2, h - 2, Math.max(0, r - 1), fill);
    }

    private static float approach(float cur, float target, float step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static double approach(double cur, double target, double step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static double clamp(double v, double min, double max) {
        return Math.max(min, Math.min(max, v));
    }
}
EOF

emit src/client/java/com/voidwalker/gui/Hud.java <<'EOF'
package com.voidwalker.gui;

import com.voidwalker.VoidwalkerClient;
import com.voidwalker.module.Module;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;

import java.util.ArrayList;
import java.util.List;

/** Vape-style arraylist: right-aligned lines with an accent bar on the right. */
public class Hud {
    private static class Entry {
        final Module module;
        float y = -1f;
        float appear = 0f;
        Entry(Module m) { this.module = m; }
    }

    private static final int ACCENT = 0xFF06A17E;
    private static final int TEXT = 0xFFFFFFFF;
    private static final int VALUE = 0xFFA3A3A3;

    private final List<Entry> entries = new ArrayList<>();
    private long lastFrame = System.nanoTime();

    public void render(GuiGraphics g) {
        Minecraft mc = Minecraft.getInstance();
        if (mc.player == null || mc.options.hideGui) return;

        long now = System.nanoTime();
        float dt = Math.min((now - lastFrame) / 1_000_000_000f, 0.1f);
        lastFrame = now;

        int sw = g.guiWidth();

        List<Module> active = new ArrayList<>();
        for (Module m : VoidwalkerClient.moduleManager.getModules()) {
            if (m.isEnabled()) active.add(m);
        }

        entries.removeIf(e -> !e.module.isEnabled());
        for (Module m : active) {
            boolean exists = false;
            for (Entry e : entries) if (e.module == m) { exists = true; break; }
            if (!exists) entries.add(new Entry(m));
        }

        entries.sort((a, b) -> Integer.compare(widthOf(mc, b.module), widthOf(mc, a.module)));

        int targetY = 4;
        for (Entry e : entries) {
            if (e.y < 0) e.y = targetY;
            else e.y = approach(e.y, targetY, dt * 14f);
            e.appear = approach(e.appear, 1f, dt * 10f);
            targetY += 11;
        }

        for (Entry e : entries) {
            String name = e.module.getName();
            String info = e.module.getHudInfo();
            int w = widthOf(mc, e.module);
            float slide = (1f - e.appear) * 40f;
            int x = (int) (sw - w - 6 + slide);
            int y = (int) e.y;
            int a = (int) (255 * e.appear);

            g.drawString(mc.font, name, x, y, withAlpha(TEXT, a), true);
            if (!info.isEmpty()) {
                int nameW = mc.font.width(name) + 4;
                g.drawString(mc.font, info, x + nameW, y, withAlpha(VALUE, a), true);
            }
            g.fill(sw - 3, y - 1, sw - 1, y + 9, withAlpha(ACCENT, a));
        }
    }

    private static int widthOf(Minecraft mc, Module m) {
        String info = m.getHudInfo();
        return mc.font.width(m.getName()) + (info.isEmpty() ? 0 : 4 + mc.font.width(info));
    }

    private static float approach(float cur, float target, float step) {
        if (cur < target) return Math.min(cur + step, target);
        return Math.max(cur - step, target);
    }

    private static int withAlpha(int color, int alpha) {
        return (alpha << 24) | (color & 0xFFFFFF);
    }
}
EOF

# ════════════════════════════════════════════════════════════
# OPTIONAL FONT (off by default — set USE_INTER=1 to enable)
# ════════════════════════════════════════════════════════════
if [ "${USE_INTER:-0}" = "1" ]; then
  echo "  [font] enabling namespaced Inter font..."
  emit src/main/resources/assets/voidwalker/font/default.json <<'EOF'
{
  "providers": [
    { "type": "ttf", "file": "voidwalker:inter.ttf", "size": 11.0, "oversample": 2.0 },
    { "type": "reference", "id": "minecraft:include/unifont" }
  ]
}
EOF
  TTF="src/main/resources/assets/voidwalker/font/inter.ttf"
  if [ ! -f "$TTF" ]; then
    mkdir -p "$(dirname "$TTF")"
    echo "  [font] fetching Inter TTF..."
    if curl -fsSL --retry 3 \
        "https://github.com/google/fonts/raw/main/ofl/inter/Inter%5Bopsz%2Cwght%5D.ttf" \
        -o "$TTF"; then
      echo "  [font] wrote $TTF ($(wc -c < "$TTF") bytes)"
    else
      rm -f "$TTF"
      echo "  [font] WARN: font fetch failed — staying on vanilla font"
    fi
  fi
  sed -i.bak 's/private static final boolean CUSTOM_FONT = false;/private static final boolean CUSTOM_FONT = true;/' \
    src/client/java/com/voidwalker/gui/ClickGUI.java 2>/dev/null || true
  rm -f src/client/java/com/voidwalker/gui/ClickGUI.java.bak
fi

# ════════════════════════════════════════════════════════════
# SCAN — ModuleList + mixins.voidwalker.json + modules.json
# ════════════════════════════════════════════════════════════
echo "  [scan] building ModuleList, mixin config, manifest..."

MOD_DIR="src/client/java/com/voidwalker/module/modules"
MIXIN_DIR="src/client/java/com/voidwalker/mixin"
MOD_LIST="src/client/java/com/voidwalker/module/ModuleList.java"
MIXIN_JSON="src/main/resources/mixins.voidwalker.json"
MANIFEST="modules.json"

declare -A BY_CAT
CAT_ORDER=(COMBAT MOVEMENT RENDER PLAYER MISC)
TOTAL=0

for f in "$MOD_DIR"/*/*.java; do
    [ -f "$f" ] || continue
    cls=$(grep -oP 'public class \K\w+(?= extends Module)' "$f" | head -1)
    [ -n "$cls" ] || continue
    cat=$(grep -oP 'Category\.\K\w+' "$f" | head -1)
    [ -n "$cat" ] || continue
    BY_CAT[$cat]+="$cls "
    TOTAL=$((TOTAL + 1))
done
echo "  [scan] $TOTAL module(s)"

{
echo "package com.voidwalker.module;"
echo
for cat in "${CAT_ORDER[@]}"; do
    mods="${BY_CAT[$cat]:-}"
    [ -n "$mods" ] || continue
    echo "import com.voidwalker.module.modules.${cat,,}.*;"
done
cat <<'HEADER'

public final class ModuleList {
    private ModuleList() {}

    public static void register(ModuleManager mm) {
HEADER

for cat in "${CAT_ORDER[@]}"; do
    mods="${BY_CAT[$cat]:-}"
    [ -n "$mods" ] || continue
    echo "        // ${cat,,}"
    for m in $mods; do
        echo "        mm.add(new $m());"
    done
done

cat <<'BODY'
    }
}
BODY
} > "$MOD_LIST"
echo "  [scan] wrote $MOD_LIST"

MIXINS=()
for f in "$MIXIN_DIR"/*.java; do
    [ -f "$f" ] || continue
    cls=$(grep -oP 'public class \K\w+' "$f" | head -1)
    [ -n "$cls" ] && MIXINS+=("$cls")
done

{
cat <<'MHEAD'
{
  "required": true,
  "minVersion": "0.8",
  "package": "com.voidwalker.mixin",
  "compatibilityLevel": "JAVA_21",
  "client": [
MHEAD
count=${#MIXINS[@]}
i=0
for mx in "${MIXINS[@]}"; do
    i=$((i + 1))
    comma=","
    [ "$i" -eq "$count" ] && comma=""
    echo "    \"$mx\"$comma"
done
cat <<'MTAIL'
  ],
  "injectors": { "defaultRequire": 1 }
}
MTAIL
} > "$MIXIN_JSON"
echo "  [scan] wrote $MIXIN_JSON (${#MIXINS[@]} mixins)"

{
echo "{"
echo "  \"total\": $TOTAL,"
echo "  \"categories\": {"
last=$((${#CAT_ORDER[@]} - 1))
for idx in "${!CAT_ORDER[@]}"; do
    cat="${CAT_ORDER[$idx]}"
    mods="${BY_CAT[$cat]:-}"
    comma=","
    [ "$idx" -eq "$last" ] && comma=""
    printf '    "%s": [' "$cat"
    first=1
    for m in $mods; do
        [ "$first" -eq 1 ] || printf ', '
        printf '"%s"' "$m"
        first=0
    done
    printf ']%s\n' "$comma"
done
echo "  }"
echo "}"
} > "$MANIFEST"
echo "  [scan] wrote $MANIFEST"

echo "generation complete."
