#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

emit() {
  local path="$1"; mkdir -p "$(dirname "$path")"
  cat > "$path"; echo "  wrote $path"
}

echo "generating Voidwalker tree (Fabric 1.21.11)..."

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
# CORE
# ════════════════════════════════════════════════════════════
emit src/client/java/com/voidwalker/VoidwalkerClient.java <<'EOF'
package com.voidwalker;

import com.mojang.blaze3d.platform.InputConstants;
import com.mojang.logging.LogUtils;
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
            moduleManager.tick();
        });

        HudRenderCallback.EVENT.register((graphics, deltaTracker) -> {
            if (hud != null) hud.render(graphics);
        });

        LOGGER.info("Voidwalker loaded — {} modules", moduleManager.getModules().size());
    }
}
EOF

emit src/client/java/com/voidwalker/module/Category.java <<'EOF'
package com.voidwalker.module;

public enum Category {
    COMBAT("Combat"),
    MOVEMENT("Movement"),
    RENDER("Render"),
    PLAYER("Player"),
    MISC("Misc");

    public final String display;
    Category(String d) { this.display = d; }
}
EOF

# ─────────────────────────────────────────────────────────
# Module base — NumberSetting + BoolSetting + ModeSetting
# ─────────────────────────────────────────────────────────
emit src/client/java/com/voidwalker/module/Module.java <<'EOF'
package com.voidwalker.module;

import net.minecraft.client.Minecraft;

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

    public Module(String name, String description, Category category) {
        this.name = name;
        this.description = description;
        this.category = category;
    }

    public String getName() { return name; }
    public String getDescription() { return description; }
    public Category getCategory() { return category; }
    public int getKeybind() { return keybind; }
    public void setKeybind(int k) { this.keybind = k; }
    public boolean isEnabled() { return enabled; }

    public void toggle() {
        enabled = !enabled;
        if (enabled) onEnable(); else onDisable();
    }

    public void setEnabled(boolean e) {
        if (enabled == e) return;
        enabled = e;
        if (enabled) onEnable(); else onDisable();
    }

    public void checkKeybind() {
        if (keybind == 0) return;
        Minecraft mc = Minecraft.getInstance();
        if (mc.getWindow() == null) return;
        boolean down = com.mojang.blaze3d.platform.InputConstants.isKeyDown(mc.getWindow(), keybind);
        if (down && !keyPressed) toggle();
        keyPressed = down;
    }

    protected void onEnable() {}
    protected void onDisable() {}
    public void onTick() {}
    public void onRender2D(int width, int height) {}
    public void onRender3D(float partialTick) {}
    public String getHudInfo() { return ""; }
    public List<Setting> getSettings() { return List.of(); }

    public abstract static class Setting {
        private final String name;
        protected Setting(String name) { this.name = name; }
        public String getName() { return name; }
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
            this.step = step;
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

        public int getIndex() { return Math.max(0, Math.min(modes.size() - 1, getter.getAsInt())); }
        public String getMode() { return modes.get(getIndex()); }
        public void cycle() { setter.accept((getIndex() + 1) % modes.size()); }
        public void setIndex(int index) { setter.accept(Math.floorMod(index, modes.size())); }
        public List<String> getModes() { return modes; }
    }
}
EOF

# ─────────────────────────────────────────────────────────
# SilentRotations — spoofed yaw/pitch for the outgoing packet only
# ─────────────────────────────────────────────────────────
emit src/client/java/com/voidwalker/util/SilentRotations.java <<'EOF'
package com.voidwalker.util;

public final class SilentRotations {
    private static float yaw = Float.NaN;
    private static float pitch = Float.NaN;
    private static float savedYaw;
    private static float savedPitch;
    private static boolean saved;

    private SilentRotations() {}

    public static void set(float y, float p) {
        yaw = y;
        pitch = p;
    }

    public static void clear() {
        yaw = Float.NaN;
        pitch = Float.NaN;
    }

    public static boolean isSet() {
        return !Float.isNaN(yaw) && !Float.isNaN(pitch);
    }

    public static float getYaw() { return yaw; }
    public static float getPitch() { return pitch; }

    public static void save(float y, float p) {
        savedYaw = y;
        savedPitch = p;
        saved = true;
    }

    public static float[] restore() {
        saved = false;
        return new float[]{ savedYaw, savedPitch };
    }

    public static boolean hasSaved() { return saved; }
}
EOF

# ─────────────────────────────────────────────────────────
# RotationUtil — angles, LOS raytrace, smoothing, jitter
# ─────────────────────────────────────────────────────────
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

# ─────────────────────────────────────────────────────────
# MixinEntity — HitBox expansion, client-side only
# ─────────────────────────────────────────────────────────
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

# ─────────────────────────────────────────────────────────
# MixinLocalPlayer — swaps yaw/pitch for the duration of
# sendPosition only, so exactly one packet per tick carries
# the spoofed rotation while the camera stays untouched.
# ─────────────────────────────────────────────────────────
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

# ════════════════════════════════════════════════════════════
# DOMAINS
# ════════════════════════════════════════════════════════════
source gen/combat.sh
source gen/gui.sh

# ════════════════════════════════════════════════════════════
# SCAN — ModuleManager + mixin config + manifest
# ════════════════════════════════════════════════════════════
echo "  [scan] building ModuleManager, mixin config, manifest..."

MOD_DIR="src/client/java/com/voidwalker/module/modules"
MIXIN_DIR="src/client/java/com/voidwalker/mixin"
MOD_MANAGER="src/client/java/com/voidwalker/module/ModuleManager.java"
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
import java.util.ArrayList;
import java.util.List;

public class ModuleManager {
    private final List<Module> modules = new ArrayList<>();

    public void init() {
HEADER

for cat in "${CAT_ORDER[@]}"; do
    mods="${BY_CAT[$cat]:-}"
    [ -n "$mods" ] || continue
    echo "        // ${cat,,}"
    for m in $mods; do
        echo "        add(new $m());"
    done
done

cat <<'BODY'
    }

    public void tick() {
        com.voidwalker.util.SilentRotations.clear();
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
BODY
} > "$MOD_MANAGER"
echo "  [scan] wrote $MOD_MANAGER"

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
