package com.sijia.flutter.sijia_page_router.page;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import android.app.Activity;

import androidx.lifecycle.Lifecycle;

import com.sijia.flutter.sijia_page_router.SJSharedEngineBinding;

import org.junit.Test;
import org.mockito.MockedConstruction;

import java.util.concurrent.atomic.AtomicReference;

import io.flutter.embedding.android.ExclusiveAppComponent;
import io.flutter.embedding.android.FlutterView;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.plugins.activity.ActivityControlSurface;
import io.flutter.plugin.platform.PlatformPlugin;
import io.flutter.plugin.view.SensitiveContentPlugin;
import io.flutter.plugin.common.BinaryMessenger;

public class SJSharedEngineBindingTest {
    @Test public void transferReleasesOldHandwritingViewAndLateDetachPreservesNewOwner() {
        try (MockedConstruction<PlatformPlugin> platforms = mockConstruction(PlatformPlugin.class);
             MockedConstruction<SensitiveContentPlugin> sensitive = mockConstruction(SensitiveContentPlugin.class)) {
            FlutterEngine engine = mock(FlutterEngine.class, RETURNS_DEEP_STUBS);
            ActivityControlSurface surface = engine.getActivityControlSurface();
            BinaryMessenger messenger = engine.getDartExecutor().getBinaryMessenger();
            AtomicReference<ExclusiveAppComponent<Activity>> owner = new AtomicReference<>();
            doAnswer(call -> {
                if (owner.get() != null) owner.get().detachFromFlutterEngine();
                owner.set(call.getArgument(0));
                return null;
            }).when(surface).attachToActivity(any(), any());
            doAnswer(call -> { owner.set(null); return null; }).when(surface).detachFromActivity();
            FlutterView firstView = mock(FlutterView.class), nextView = mock(FlutterView.class);
            Activity activity = mock(Activity.class);
            Lifecycle lifecycle = mock(Lifecycle.class);
            PlatformPlugin.PlatformPluginDelegate delegate = mock(PlatformPlugin.PlatformPluginDelegate.class);
            SJSharedEngineBinding first = new SJSharedEngineBinding(activity, lifecycle, engine, firstView, delegate);
            SJSharedEngineBinding next = new SJSharedEngineBinding(activity, lifecycle, engine, nextView, delegate);
            first.resume();
            next.resume();
            verify(firstView).detachFromFlutterEngine();
            verify(engine.getScribeChannel()).setScribeMethodHandler(null);
            verify(messenger).setMessageHandler(eq("flutter/keyboard"), any(BinaryMessenger.BinaryMessageHandler.class));
            first.detachFromFlutterEngine();
            verify(nextView, never()).detachFromFlutterEngine();
            verify(platforms.constructed().get(1), never()).destroy();
            verify(engine.getScribeChannel()).setScribeMethodHandler(null);
            next.detachFromFlutterEngine();
            verify(engine.getScribeChannel(), times(2)).setScribeMethodHandler(null);
            verify(messenger, times(2)).setMessageHandler(eq("flutter/keyboard"), any(BinaryMessenger.BinaryMessageHandler.class));
            verify(nextView).detachFromFlutterEngine();
        }
    }
}
