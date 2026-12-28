package com.voidwalker.event;

public abstract class Event implements ICancelableEvent {
    private boolean canceled;
    @Override public boolean isCanceled() { return canceled; }
    @Override public void setCanceled(boolean canceled) { this.canceled = canceled; }
    public void cancel() { this.canceled = true; }
}
