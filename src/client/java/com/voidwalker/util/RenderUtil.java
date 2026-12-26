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
