package com.sijia.flutter.sijia_page_router;

import android.app.Activity;
import android.app.Application;
import android.os.Bundle;
import android.view.View;
import android.view.ViewTreeObserver;

import java.lang.ref.WeakReference;
import java.util.Collections;
import java.util.Set;
import java.util.WeakHashMap;

import io.flutter.embedding.engine.FlutterEngine;

/**
 * Keeps headless Dart work running while any native or Flutter Activity is in the foreground.
 */
final class SJSharedEngineLifecycle implements ViewTreeObserver.OnWindowFocusChangeListener,
        Application.ActivityLifecycleCallbacks,
        FlutterEngine.EngineLifecycleListener {
    private final Application application;
    private final FlutterEngine engine;
    private final Set<Activity> started = Collections.newSetFromMap(new WeakHashMap<>());
    private WeakReference<View> focusedView = new WeakReference<>(null);

    SJSharedEngineLifecycle(Application application, FlutterEngine engine) {
        this.application = application;
        this.engine = engine;
        application.registerActivityLifecycleCallbacks(this);
        engine.addEngineLifecycleListener(this);
    }

    @Override
    public void onActivityCreated(Activity activity, Bundle state) {
    }

    @Override
    public void onActivitySaveInstanceState(Activity activity, Bundle state) {
    }

    @Override
    public void onActivityDestroyed(Activity activity) {
    }

    @Override
    public void onActivityStarted(Activity activity) {
        started.add(activity);
    }

    @Override
    public void onActivityResumed(Activity activity) {
        started.add(activity);
        clearFocusListener();
        View view = activity.getWindow().getDecorView();
        focusedView = new WeakReference<>(view);
        view.getViewTreeObserver().addOnWindowFocusChangeListener(this);
        engine.getLifecycleChannel().appIsResumed();
        onWindowFocusChanged(activity.hasWindowFocus());
    }

    @Override
    public void onActivityPaused(Activity activity) {
        clearFocusListener();
        engine.getLifecycleChannel().appIsInactive();
    }

    @Override
    public void onActivityStopped(Activity activity) {
        started.remove(activity);
        if (started.isEmpty()) {
            engine.getLifecycleChannel().appIsPaused();
        }
    }

    @Override
    public void onWindowFocusChanged(boolean focused) {
        if (focused) engine.getLifecycleChannel().aWindowIsFocused();
        else engine.getLifecycleChannel().noWindowsAreFocused();
    }

    private void clearFocusListener() {
        View view = focusedView.get();
        if (view != null && view.getViewTreeObserver().isAlive()) {
            view.getViewTreeObserver().removeOnWindowFocusChangeListener(this);
        }
        focusedView.clear();
    }

    @Override
    public void onPreEngineRestart() {
    }

    @Override
    public void onEngineWillDestroy() {
        application.unregisterActivityLifecycleCallbacks(this);
        clearFocusListener();
        started.clear();
    }
}
