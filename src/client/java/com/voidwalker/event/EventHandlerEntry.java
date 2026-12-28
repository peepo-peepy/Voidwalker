package com.voidwalker.event;

import java.lang.reflect.Method;

public record EventHandlerEntry(Method method, EventPriority priority, boolean skipCanceled) {
}
