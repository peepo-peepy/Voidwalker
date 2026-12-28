package com.voidwalker.event;

import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class EventListenerRegistration {
    public record HandlerRef(EventListener listener, EventHandlerEntry handler) {}

    private final EventListener listener;
    private final Map<Class<? extends IEvent>, List<EventHandlerEntry>> handlers = new HashMap<>();

    @SuppressWarnings("unchecked")
    public EventListenerRegistration(EventListener listener) {
        this.listener = listener;
        for (Method method : listener.getClass().getMethods()) {
            EventHandler annotation = method.getAnnotation(EventHandler.class);
            if (annotation == null) continue;
            if (method.getParameterCount() != 1) continue;
            Class<?> param = method.getParameterTypes()[0];
            if (!IEvent.class.isAssignableFrom(param)) continue;
            try {
                method.setAccessible(true);
            } catch (Throwable ignored) {
                continue;
            }
            handlers.computeIfAbsent((Class<? extends IEvent>) param, k -> new ArrayList<>())
                    .add(new EventHandlerEntry(method, annotation.priority(), annotation.skipCanceled()));
        }
    }

    public EventListener getListener() { return listener; }
    public Map<Class<? extends IEvent>, List<EventHandlerEntry>> getHandlers() { return handlers; }
}
