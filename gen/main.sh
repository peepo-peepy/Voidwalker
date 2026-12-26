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
# BUILD FILES — Fabric Loom 1.17.x, Java 21, MC 1.21.11
# ════════════════════════════════════════════════════════════
emit build.gradle <<'EOF'
plugins {
    id 'fabric-loom' version '1.17-SNAPSHOT'
    id 'maven-publish'
}

version = project.mod_version
group = project.maven_group

base {
    archivesName = project.archives_base_name
}

repositories {
    mavenCentral()
}

loom {
    officialMojangMappings()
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
    filesMatching("fabric.mod.json") {
        expand "version": project.version
    }
}

jar {
    from("LICENSE") {
        rename { "${it}_${project.base.archivesName.get()}" }
    }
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
# CORE — ClientModInitializer instead of @Mod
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
            "category.voidwalker"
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

emit src/client/java/com/voidwalker/module/Module.java <<'EOF'
package com.voidwalker.module;

import net.minecraft.client.Minecraft;
import org.lwjgl.glfw.GLFW;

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
        boolean down = GLFW.glfwGetKey(mc.getWindow().getWindow(), keybind) == GLFW.GLFW_PRESS;
        if (down && !keyPressed) toggle();
        keyPressed = down;
    }

    protected void onEnable() {}
    protected void onDisable() {}
    public void onTick() {}
    public void onRender2D(int width, int height) {}
    public void onRender3D(float partialTick) {}
    public String getHudInfo() { return ""; }
}
EOF

emit src/client/java/com/voidwalker/util/RenderUtil.java <<'EOF'
package com.voidwalker.util;

import com.mojang.blaze3d.systems.RenderSystem;
import com.mojang.blaze3d.vertex.*;
import net.minecraft.client.renderer.GameRenderer;
import org.joml.Matrix4f;

public class RenderUtil {
    public static void drawLine2D(PoseStack ps, float x1, float y1, float x2, float y2, int color) {
        Matrix4f m = ps.last().pose();
        float a = (color >> 24 & 0xFF) / 255f;
        float r = (color >> 16 & 0xFF) / 255f;
        float g = (color >> 8 & 0xFF) / 255f;
        float b = (color & 0xFF) / 255f;
        RenderSystem.enableBlend();
        RenderSystem.setShader(GameRenderer::getPositionColorShader);
        BufferBuilder bb = Tesselator.getInstance().getBuilder();
        bb.begin(VertexFormat.Mode.DEBUG_LINES, DefaultVertexFormat.POSITION_COLOR);
        bb.vertex(m, x1, y1, 0).color(r, g, b, a).endVertex();
        bb.vertex(m, x2, y2, 0).color(r, g, b, a).endVertex();
        Tesselator.getInstance().end();
        RenderSystem.disableBlend();
    }

    public static void fillRect(PoseStack ps, float x, float y, float w, float h, int color) {
        Matrix4f m = ps.last().pose();
        float a = (color >> 24 & 0xFF) / 255f;
        float r = (color >> 16 & 0xFF) / 255f;
        float g = (color >> 8 & 0xFF) / 255f;
        float b = (color & 0xFF) / 255f;
        RenderSystem.enableBlend();
        RenderSystem.setShader(GameRenderer::getPositionColorShader);
        BufferBuilder bb = Tesselator.getInstance().getBuilder();
        bb.begin(VertexFormat.Mode.QUADS, DefaultVertexFormat.POSITION_COLOR);
        bb.vertex(m, x, y + h, 0).color(r, g, b, a).endVertex();
        bb.vertex(m, x + w, y + h, 0).color(r, g, b, a).endVertex();
        bb.vertex(m, x + w, y, 0).color(r, g, b, a).endVertex();
        bb.vertex(m, x, y, 0).color(r, g, b, a).endVertex();
        Tesselator.getInstance().end();
        RenderSystem.disableBlend();
    }
}
EOF

emit src/client/java/com/voidwalker/util/RotationUtil.java <<'EOF'
package com.voidwalker.util;

import net.minecraft.world.entity.Entity;
import net.minecraft.world.phys.Vec3;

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

    public static void snapTo(Entity viewer, Entity target) {
        float[] a = toEntity(viewer, target);
        viewer.setYRot(a[0]);
        viewer.setXRot(a[1]);
    }
}
EOF

# ════════════════════════════════════════════════════════════
# MIXINS — client-side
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

emit src/client/java/com/voidwalker/mixin/MixinEntity.java <<'EOF'
package com.voidwalker.mixin;

import net.fabricmc.api.EnvType;
import net.fabricmc.api.Environment;
import net.minecraft.world.entity.Entity;
import org.spongepowered.asm.mixin.Mixin;

@Environment(EnvType.CLIENT)
@Mixin(Entity.class)
public class MixinEntity {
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
cat <<'HEADER'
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
