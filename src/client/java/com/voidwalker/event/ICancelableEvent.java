package com.voidwalker.event;

public interface ICancelableEvent extends IEvent {
    boolean isCanceled();
    void setCanceled(boolean canceled);
    default boolean fire() { return !isCanceled(); }
}
