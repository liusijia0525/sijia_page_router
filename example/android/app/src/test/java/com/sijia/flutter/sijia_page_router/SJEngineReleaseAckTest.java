package com.sijia.flutter.sijia_page_router;

import static org.junit.Assert.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import android.os.Handler;
import android.os.Looper;

import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.mockito.MockedConstruction;
import org.mockito.MockedStatic;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.List;
import java.util.Queue;
import java.util.concurrent.atomic.AtomicReference;

import io.flutter.embedding.engine.FlutterEngine;

public class SJEngineReleaseAckTest {
    private final Queue<Runnable> messages = new ArrayDeque<>();
    private final List<Runnable> timeouts = new ArrayList<>();
    private MockedStatic<Looper> looper;
    private MockedStatic<SJPageRouteLog> log;
    private MockedStatic<SJFlutterEngineManager> managers;
    private MockedConstruction<Handler> handlers;
    private SJFlutterEngineManager manager;
    private SJPageRoutePlugin plugin;
    private SJEngineReleaseAck ack;

    @Before public void setUp() {
        looper = mockStatic(Looper.class);
        log = mockStatic(SJPageRouteLog.class);
        managers = mockStatic(SJFlutterEngineManager.class);
        manager = mock(SJFlutterEngineManager.class);
        managers.when(SJFlutterEngineManager::shared).thenReturn(manager);
        handlers = mockConstruction(Handler.class, (handler, context) -> {
            when(handler.post(any())).thenAnswer(call -> messages.add(call.getArgument(0)));
            when(handler.postDelayed(any(), anyLong())).thenAnswer(call -> timeouts.add(call.getArgument(0)));
            doAnswer(call -> { timeouts.remove(call.getArgument(0)); return null; }).when(handler).removeCallbacks(any());
        });
        plugin = mock(SJPageRoutePlugin.class);
        ack = new SJEngineReleaseAck(plugin);
    }

    @After public void tearDown() {
        SJPageManager.removeEngines(plugin);
        handlers.close();
        managers.close();
        log.close();
        looper.close();
    }

    private FlutterEngine engine() {
        FlutterEngine engine = mock(FlutterEngine.class, RETURNS_DEEP_STUBS);
        when(engine.getPlugins().get(SJPageRoutePlugin.class)).thenReturn(plugin);
        return engine;
    }

    private void drain() {
        while (!messages.isEmpty()) messages.remove().run();
    }

    private boolean confirm(String pageId) {
        AtomicReference<Boolean> result = new AtomicReference<>();
        ack.acknowledge(pageId, result::set);
        return result.get();
    }

    @Test public void acknowledgementWaitsForSdkDetachAndDestroysOnce() {
        FlutterEngine engine = engine();
        ack.onHostAttached("a", engine);
        assertTrue(ack.onDestroy("a", engine, null, true, () -> {}));
        assertTrue(confirm("a"));
        drain();
        verify(engine, never()).destroy();
        ack.onHostDetached("a", engine);
        drain();
        verify(engine).destroy();
        assertNull(SJPageManager.engine("a"));
        assertFalse(confirm("a"));
        assertTrue(timeouts.isEmpty());
    }

    @Test public void sharedEngineSurvivesEvenWhenHostRequestsDestruction() {
        FlutterEngine engine = engine();
        when(manager.isSharedEngine(engine)).thenReturn(true);
        ack.onHostAttached("a", engine);
        ack.onHostAttached("b", engine);
        ack.onDestroy("b", engine, null, true, () -> {});
        ack.onHostDetached("b", engine);
        assertTrue(confirm("b"));
        drain();
        assertSame(engine, SJPageManager.engine("a"));
        assertNull(SJPageManager.engine("b"));
        verify(engine, never()).destroy();
    }

    @Test public void lateOldAcknowledgementCannotRemoveRecreatedEngine() {
        FlutterEngine oldEngine = engine(), newEngine = engine();
        ack.onHostAttached("a", oldEngine);
        ack.onDestroy("a", oldEngine, null, true, () -> {});
        ack.onHostAttached("a", newEngine);
        ack.onHostDetached("a", oldEngine);
        assertTrue(confirm("a"));
        drain();
        assertSame(newEngine, SJPageManager.engine("a"));
        verify(oldEngine).destroy();
        verify(newEngine, never()).destroy();
    }

    @Test public void recreatedSharedHostCancelsOldPendingRelease() {
        FlutterEngine engine = engine();
        when(manager.isSharedEngine(engine)).thenReturn(true);
        ack.onHostAttached("a", engine);
        ack.onDestroy("a", engine, null, true, () -> {});
        ack.onHostDetached("a", engine);
        assertTrue(confirm("a"));
        ack.onHostAttached("a", engine);
        drain();
        assertSame(engine, SJPageManager.engine("a"));
        verify(engine, never()).destroy();
        assertFalse(confirm("a"));
        assertTrue(timeouts.isEmpty());
    }

    @Test public void timeoutStillWaitsForSdkDetach() {
        FlutterEngine engine = engine();
        ack.onHostAttached("a", engine);
        ack.onDestroy("a", engine, null, true, () -> {});
        timeouts.get(0).run();
        drain();
        verify(engine, never()).destroy();
        ack.onHostDetached("a", engine);
        drain();
        verify(engine).destroy();
    }

    @Test public void duplicateDestroyNotifiesDartOnce() {
        FlutterEngine engine = engine();
        Runnable notify = mock(Runnable.class);
        ack.onHostAttached("a", engine);
        assertTrue(ack.onDestroy("a", engine, null, false, notify));
        assertTrue(ack.onDestroy("a", engine, null, false, notify));
        verify(notify).run();
        ack.onHostDetached("a", engine);
        assertTrue(confirm("a"));
        drain();
        verify(engine, never()).destroy();
        assertNull(SJPageManager.engine("a"));
    }
}
