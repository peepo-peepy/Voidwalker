package com.voidwalker.module.modules.combat;

import com.voidwalker.module.Category;
import com.voidwalker.module.Module;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.item.Items;
import net.minecraft.world.phys.BlockHitResult;

public class Surround extends Module {
    public Surround() { super("Surround", "Places obsidian ring around player", Category.COMBAT); }

    @Override
    public void onTick() {
        if (mc.player == null || mc.level == null || mc.gameMode == null) return;
        BlockPos base = mc.player.blockPosition();
        BlockPos[] ring = {
            base.offset(1, 0, 0), base.offset(-1, 0, 0),
            base.offset(0, 0, 1), base.offset(0, 0, -1)
        };
        int slot = -1;
        for (int i = 0; i < 9; i++) {
            if (mc.player.getInventory().items.get(i).is(Items.OBSIDIAN)) {
                slot = i; break;
            }
        }
        if (slot < 0) return;
        for (BlockPos p : ring) {
            if (mc.level.getBlockState(p).isAir()) {
                mc.player.getInventory().selected = slot;
                mc.gameMode.useItemOn(mc.player, mc.level,
                    mc.player.getMainHandItem(),
                    InteractionHand.MAIN_HAND,
                    new BlockHitResult(p.getCenter(), Direction.UP, p, false));
                return;
            }
        }
    }
    @Override public String getHudInfo() { return "ring"; }
}
