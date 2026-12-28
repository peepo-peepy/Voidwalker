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

    public Surround() { super("Surround", "Places an obsidian ring around the player", Category.COMBAT); }

    @Override protected void onEnable() {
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
