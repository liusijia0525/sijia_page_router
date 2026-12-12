package com.sijia.flutter.sijia_page_router;

import android.app.Activity;

import androidx.annotation.NonNull;
import androidx.annotation.UiThread;
import androidx.lifecycle.Lifecycle;

import io.flutter.embedding.android.ExclusiveAppComponent;
import io.flutter.embedding.android.FlutterView;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.systemchannels.KeyboardChannel;
import io.flutter.plugin.platform.PlatformPlugin;
import io.flutter.plugin.view.SensitiveContentPlugin;

/**
 * A shared engine has one rendering view and one Activity plugin binding at a time.
 * The SDK delegate keeps the logical host alive;
 * this object transfers only its public ActivityControlSurface, FlutterView and window plugins.
 */
@UiThread
public final class SJSharedEngineBinding implements ExclusiveAppComponent<Activity> {
    private final Activity activity;
    private final Lifecycle lifecycle;
    private final FlutterEngine engine;
    private final FlutterView view;
    private final PlatformPlugin.PlatformPluginDelegate delegate;
    private PlatformPlugin platformPlugin;
    private SensitiveContentPlugin sensitiveContentPlugin;
    private boolean attached;

    public SJSharedEngineBinding(Activity activity, Lifecycle lifecycle, FlutterEngine engine,
                               FlutterView view, PlatformPlugin.PlatformPluginDelegate delegate) {
        this.activity = activity;
        this.lifecycle = lifecycle;
        this.engine = engine;
        this.view = view;
        this.delegate = delegate;
    }

    void attachToFlutterEngine() {
        if (attached) {
            return;
        }
        // This evicts the previous binding before installing any new window handlers.
        engine.getActivityControlSurface().attachToActivity(this, lifecycle);
        attached = true;
        platformPlugin = new PlatformPlugin(activity, engine.getPlatformChannel(), delegate);
        sensitiveContentPlugin = new SensitiveContentPlugin(view.getId(), activity, engine.getSensitiveContentChannel());
        view.attachToFlutterEngine(engine);
        platformPlugin.updateSystemUiOverlays();
    }

    public void resume() {
        attachToFlutterEngine();
        engine.getRenderer().restoreSurfaceProducers();
    }

    @Override
    public void detachFromFlutterEngine() {
        if (!attached) {
            return;
        }
        attached = false;
        view.detachFromFlutterEngine();
        // Flutter 3.38 leaves handwriting and keyboard handlers pointing to the old View.
        // Clear them only while this binding owns the engine, before another View attaches.
        engine.getScribeChannel().setScribeMethodHandler(null);
        // Headless Dart may query keyboard state. The default channel replies with an empty state.
        new KeyboardChannel(engine.getDartExecutor().getBinaryMessenger());
        platformPlugin.destroy();
        platformPlugin = null;
        sensitiveContentPlugin.destroy();
        sensitiveContentPlugin = null;
        if (activity.isChangingConfigurations()) {
            engine.getActivityControlSurface().detachFromActivityForConfigChanges();
        } else {
            engine.getActivityControlSurface().detachFromActivity();
        }
    }

    @NonNull
    @Override
    public Activity getAppComponent() {
        return activity;
    }
}
