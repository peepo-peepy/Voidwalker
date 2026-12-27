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
