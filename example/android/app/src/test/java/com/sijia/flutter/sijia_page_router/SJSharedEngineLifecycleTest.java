package com.sijia.flutter.sijia_page_router;

import static org.mockito.Mockito.*;

import android.app.Activity;
import android.app.Application;

import org.junit.Test;

import io.flutter.embedding.engine.FlutterEngine;

public class SJSharedEngineLifecycleTest {
    @Test public void nativeForegroundKeepsSharedDartRunningWhenFlutterActivityStops() {
        Application app = mock(Application.class);
        FlutterEngine engine = mock(FlutterEngine.class, RETURNS_DEEP_STUBS);
        Activity flutter = mock(Activity.class, RETURNS_DEEP_STUBS);
        Activity nativePage = mock(Activity.class, RETURNS_DEEP_STUBS);
        SJSharedEngineLifecycle lifecycle = new SJSharedEngineLifecycle(app, engine);
        lifecycle.onActivityStarted(flutter);
        lifecycle.onActivityResumed(flutter);
        lifecycle.onActivityPaused(flutter);
        lifecycle.onActivityStarted(nativePage);
        lifecycle.onActivityResumed(nativePage);
        lifecycle.onActivityStopped(flutter);
        verify(engine.getLifecycleChannel(), times(2)).appIsResumed();
        verify(engine.getLifecycleChannel(), never()).appIsPaused();
        lifecycle.onActivityPaused(nativePage);
        lifecycle.onActivityStopped(nativePage);
        verify(engine.getLifecycleChannel()).appIsPaused();
    }

    @Test public void destroyingSharedEngineUnregistersApplicationObservation() {
        Application app = mock(Application.class);
        FlutterEngine engine = mock(FlutterEngine.class, RETURNS_DEEP_STUBS);
        SJSharedEngineLifecycle lifecycle = new SJSharedEngineLifecycle(app, engine);
        verify(app).registerActivityLifecycleCallbacks(lifecycle);
        lifecycle.onEngineWillDestroy();
        verify(app).unregisterActivityLifecycleCallbacks(lifecycle);
    }
}
