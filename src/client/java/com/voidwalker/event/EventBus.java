package com.voidwalker.event;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.LongAdder;

public final class EventBus {
    public static final EventBus INSTANCE = new EventBus();

    private final Map<Class<? extends IEvent>, List<EventListenerRegistration>> registrationsByEventType
            = new ConcurrentHashMap<>();
    private final Map<EventListener, EventListenerRegistration> registrationsByListener
            = new ConcurrentHashMap<>();
    private final Map<Class<? extends IEvent>, AtomicInteger> listenerCountersByEventType
            = new ConcurrentHashMap<>();
    private final Map<Class<? extends IEvent>, LongAdder> dispatchCount
            = new ConcurrentHashMap<>();
    private final Map<Class<? extends IEvent>, LongAdder> totalNanos
            = new ConcurrentHashMap<>();

    private EventBus() {}

    public synchronized void registerListener(EventListener listener) {
        if (listener == null) return;
        if (registrationsByListener.containsKey(listener)) return;
        EventListenerRegistration registration = new EventListenerRegistration(listener);
        registrationsByListener.put(listener, registration);
        for (Map.Entry<Class<? extends IEvent>, List<EventHandlerEntry>> entry
                : registration.getHandlers().entrySet()) {
            registrationsByEventType
                    .computeIfAbsent(entry.getKey(), k -> Collections.synchronizedList(new ArrayList<>()))
                    .add(registration);
            listenerCountersByEventType
                    .computeIfAbsent(entry.getKey(), k -> new AtomicInteger())
                    .incrementAndGet();
        }
    }

    public synchronized void unregisterListener(EventListener listener) {
        if (listener == null) return;
        EventListenerRegistration registration = registrationsByListener.remove(listener);
        if (registration == null) return;
        for (Class<? extends IEvent> type : registration.getHandlers().keySet()) {
            List<EventListenerRegistration> list = registrationsByEventType.get(type);
            if (list != null) list.remove(registration);
            AtomicInteger counter = listenerCountersByEventType.get(type);
            if (counter != null) counter.decrementAndGet();
        }
    }

    public boolean hasListeners(Class<? extends IEvent> type) {
        AtomicInteger counter = listenerCountersByEventType.get(type);
        return counter != null && counter.get() > 0;
    }

    public boolean post(IEvent event) {
        if (event == null) return true;
        Class<? extends IEvent> type = event.getClass();
        List<EventListenerRegistration> registrations = registrationsByEventType.get(type);
        if (registrations == null || registrations.isEmpty()) {
            return !(event instanceof ICancelableEvent cancelable) || !cancelable.isCanceled();
        }

        List<EventListenerRegistration.HandlerRef> calls = new ArrayList<>();
        for (EventListenerRegistration registration : registrations) {
            for (EventHandlerEntry handler : registration.getHandlers().getOrDefault(type, List.of())) {
                calls.add(new EventListenerRegistration.HandlerRef(registration.getListener(), handler));
            }
        }
        calls.sort(Comparator.comparingInt(ref -> ref.handler().priority().ordinal()));

        long start = System.nanoTime();
        for (EventListenerRegistration.HandlerRef call : calls) {
            if (event instanceof ICancelableEvent cancelable
                    && cancelable.isCanceled()
                    && call.handler().skipCanceled()) {
                continue;
            }
            try {
                call.handler().method().invoke(call.listener(), event);
            } catch (Throwable ignored) {}
        }
        long elapsed = System.nanoTime() - start;

        dispatchCount.computeIfAbsent(type, k -> new LongAdder()).increment();
        totalNanos.computeIfAbsent(type, k -> new LongAdder()).add(elapsed);

        return !(event instanceof ICancelableEvent cancelable) || !cancelable.isCanceled();
    }

    public long getDispatchCount(Class<? extends IEvent> type) {
        LongAdder adder = dispatchCount.get(type);
        return adder == null ? 0L : adder.sum();
    }

    public long getTotalNanos(Class<? extends IEvent> type) {
        LongAdder adder = totalNanos.get(type);
        return adder == null ? 0L : adder.sum();
    }
}
