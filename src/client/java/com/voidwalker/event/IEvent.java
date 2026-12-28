package com.voidwalker.event;

public interface IEvent {
    default boolean isCancelable() { return this instanceof ICancelableEvent; }
}
