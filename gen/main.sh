#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

emit() {
  local path="$1"; mkdir -p "$(dirname "$path")"
  cat > "$path"; echo "  wrote $path"
}

echo "generating Voidwalker tree..."

# ════════════════════════════════════════════════════════════
# BUILD FILES
# ════════════════════════════════════════════════════════════
emit build.gradle <<'EOF'
plugins {
    id 'net.minecraftforge.gradle' version '[6.0,6.2)'
    id 'org.spongepowered.mixin' version '0.7.+'
}
version = '1.0.0'
group = 'com.voidwalker'
archivesBaseName = 'voidwalker'
java.toolchain.languageVersion = JavaLanguageVersion.of(17)
minecraft {
    mappings channel: 'official', version: '1.20.1'
    runs {
        client {
            workingDirectory project.file('run')
            property 'forge.logging.markers', 'REGISTRIES'
            property 'mixin.env.remapRefMap', 'true'
            property 'mixin.env.refMapRemappingFile', "${buildDir}/createSrgToMcp/output.srg"
        }
    }
}
mixin {
    add sourceSets.main, 'voidwalker.refmap.json'
    config 'mixins.voidwalker.json'
}
dependencies {
    minecraft 'net.minecraftforge:forge:1.20.1-47.2.0'
    annotationProcessor 'org.spongepowered:mixin:0.8.5:processor'
}
jar {
    manifest {
        attributes([
            'Specification-Title': 'voidwalker',
            'MixinConfigs': 'mixins.voidwalker.json',
            'Implementation-Title': 'Voidwalker'
        ])
    }
}
EOF

emit gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx3G
org.gradle.daemon=false
EOF

emit settings.gradle <<'EOF'
pluginManagement {
    repositories {
        gradlePluginPortal()
        maven { url = 'https://maven.minecraftforge.net/' }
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
EOF

emit src/main/resources/META-INF/mods.toml <<'EOF'
modLoader="javafml"
loaderVersion="[47,)"
license="All Rights Reserved"

[[mods]]
modId="voidwalker"
version="1.0.0"
displayName="Voidwalker"
description="voidwalker client"

[[dependencies.voidwalker]]
    modId="forge"
    mandatory=true
    versionRange="[47,)"
    ordering="NONE"
    side="CLIENT"

[[dependencies.voidwalker]]
    modId="minecraft"
    mandatory=true
    versionRange="[1.20.1,1.20.2)"
    ordering="NONE"
    side="CLIENT"
EOF

# ════════════════════════════════════════════════════════════
# CORE JAVA
# ════════════════════════════════════════════════════════════
emit src/main/java/com/voidwalker/Voidwalker.java <<'EOF'
package com.voidwalker;

import com.mojang.logging.LogUtils;
import com.voidwalker.event.EventBus;
import com.voidwalker.gui.ClickGUI;
import com.voidwalker.gui.Hud;
import com.voidwalker.module.ModuleManager;
import net.minecraft.client.Minecraft;
import net.minecraftforge.client.event.ClientPlayerNetworkEvent;
import net.minecraftforge.client.event.InputEvent;
import net.minecraftforge.client.event.RenderGuiEvent;
import net.minecraftforge.common.MinecraftForge;
import net.minecraftforge.event.TickEvent;
import net.minecraftforge.eventbus.api.SubscribeEvent;
import net.minecraftforge.fml.common.Mod;
import net.minecraftforge.fml.event.lifecycle.FMLClientSetupEvent;
import net.minecraftforge.fml.javafmlmod.FMLJavaModLoadingContext;
import org.lwjgl.glfw.GLFW;
import org.slf4j.Logger;

@Mod(Voidwalker.MODID)
public class Voidwalker {
    public static final String MODID = "voidwalker";
    public static final Logger LOGGER = LogUtils.getLogger();
    public static Voidwalker INSTANCE;
    public static ModuleManager moduleManager;
    public static Hud hud;
    public static ClickGUI clickGUI;

    public Voidwalker() {
        INSTANCE = this;
        FMLJavaModLoadingContext.get().getModEventBus().addListener(this::onClientSetup);
        MinecraftForge.EVENT_BUS.register(this);
    }

    private void onClientSetup(FMLClientSetupEvent e) {
        moduleManager = new ModuleManager();
        hud = new Hud();
        clickGUI = new ClickGUI();
        moduleManager.init();
        LOGGER.info("Voidwalker loaded — {} modules", moduleManager.getModules().size());
    }

    @SubscribeEvent
    public void onTick(TickEvent.ClientTickEvent e) {
        if (e.phase != TickEvent.Phase.END) return;
        EventBus.post(new com.voidwalker.event.TickEvent());
    }

    @SubscribeEvent
    public void onRenderGui(RenderGuiEvent.Post e) {
        if (hud != null) hud.render(e.getGuiGraphics(), e.getPartialTick());
    }

    @SubscribeEvent
    public void onKey(InputEvent.Key e) {
        if (e.getAction() != GLFW.GLFW_PRESS) return;
        if (e.getKey() == GLFW.GLFW_KEY_RIGHT_SHIFT) {
            Minecraft.getInstance().setScreen(clickGUI);
        }
        EventBus.post(new com.voidwalker.event.KeyEvent(e.getKey()));
    }

    @SubscribeEvent
    public void onLogout(ClientPlayerNetworkEvent.LoggingOut e) {
        if (moduleManager != null) moduleManager.disableAll();
    }
}
EOF

emit src/main/java/com/voidwalker/event/EventBus.java <<'EOF'
package com.voidwalker.event;

import java.util.ArrayList;
import java.util.List;
import java.util.function.Consumer;

public class EventBus {
    private static final List<Consumer<Object>> handlers = new ArrayList<>();

    @SuppressWarnings("unchecked")
    public static <T> void subscribe(Consumer<T> handler) {
        handlers.add((Consumer<Object>) handler);
    }

    public static void post(Object event) {
        for (Consumer<Object> h : handlers) {
            try { h.accept(event); } catch (Exception ignored) {}
        }
    }
}
EOF

emit src/main/java/com/voidwalker/event/TickEvent.java <<'EOF'
package com.voidwalker.event;
public class TickEvent {}
EOF

emit src/main/java/com/voidwalker/event/KeyEvent.java <<'EOF'
package com.voidwalker.event;
public class KeyEvent {
    public final int key;
    public KeyEvent(int k) { this.key = k; }
}
EOF

emit src/main/java/com/voidwalker/event/PacketEvent.java <<'EOF'
package com.voidwalker.event;
import net.minecraft.network.protocol.Packet;
public class PacketEvent {
    public final Packet<?> packet;
    public boolean cancelled;
    public PacketEvent(Packet<?> p) { this.packet = p; }
}
EOF

emit src/main/java/com/voidwalker/event/Render3DEvent.java <<'EOF'
package com.voidwalker.event;
public class Render3DEvent {
    public final float partialTick;
    public Render3DEvent(float pt) { this.partialTick = pt; }
}
EOF

emit src/main/java/com/voidwalker/module/Category.java <<'EOF'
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

emit src/main/java/com/voidwalker/module/Module.java <<'EOF'
package com.voidwalker.module;

import net.minecraft.client.Minecraft;

public abstract class Module {
    protected final Minecraft mc = Minecraft.getInstance();
    private final String name;
    private final String description;
    private final Category category;
    private int keybind = 0;
    private boolean enabled;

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

    protected void onEnable() {}
    protected void onDisable() {}
    public void onTick() {}
    public void onRender2D(int width, int height) {}
    public void onRender3D(float partialTick) {}
    public void onKey(int key) {}
    public String getHudInfo() { return ""; }
}
EOF

emit src/main/java/com/voidwalker/util/RenderUtil.java <<'EOF'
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

emit src/main/java/com/voidwalker/util/RotationUtil.java <<'EOF'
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

emit src/main/java/com/voidwalker/mixin/MixinMinecraft.java <<'EOF'
package com.voidwalker.mixin;

import net.minecraft.client.Minecraft;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(Minecraft.class)
public class MixinMinecraft {
    @Inject(method = "tick", at = @At("HEAD"))
    private void onTick(CallbackInfo ci) {
    }
}
EOF

emit src/main/java/com/voidwalker/mixin/MixinPlayer.java <<'EOF'
package com.voidwalker.mixin;

import net.minecraft.world.entity.player.Player;
import org.spongepowered.asm.mixin.Mixin;

@Mixin(Player.class)
public class MixinPlayer {
}
EOF

emit src/main/java/com/voidwalker/mixin/MixinEntity.java <<'EOF'
package com.voidwalker.mixin;

import net.minecraft.world.entity.Entity;
import org.spongepowered.asm.mixin.Mixin;

@Mixin(Entity.class)
public class MixinEntity {
}
EOF

emit src/main/java/com/voidwalker/mixin/MixinRenderManager.java <<'EOF'
package com.voidwalker.mixin;

import net.minecraft.client.renderer.entity.EntityRenderDispatcher;
import org.spongepowered.asm.mixin.Mixin;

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
# SCAN + REGENERATE ModuleManager / mixins json / manifest
# ════════════════════════════════════════════════════════════
echo "  [scan] building ModuleManager, mixin config, manifest..."

MOD_DIR="src/main/java/com/voidwalker/module/modules"
MIXIN_DIR="src/main/java/com/voidwalker/mixin"
MOD_MANAGER="src/main/java/com/voidwalker/module/ModuleManager.java"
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

import com.voidwalker.event.EventBus;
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
        EventBus.subscribe((com.voidwalker.event.TickEvent e) -> {
            for (Module m : modules) if (m.isEnabled()) m.onTick();
        });
        EventBus.subscribe((com.voidwalker.event.KeyEvent e) -> {
            for (Module m : modules) if (m.getKeybind() == e.key && e.key != 0) m.toggle();
        });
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
  "compatibilityLevel": "JAVA_17",
  "refmap": "voidwalker.refmap.json",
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
