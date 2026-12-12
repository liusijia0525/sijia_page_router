package com.sijia.flutter.sijia_page_router;

import android.content.Context;
import android.app.Application;

import androidx.annotation.NonNull;
import androidx.annotation.UiThread;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.FlutterEngineGroup;
import io.flutter.embedding.engine.dart.DartExecutor;

/**
 * Creates page engines and retains the optional process-wide shared engine.
 */
public final class SJFlutterEngineManager {
    private static final SJFlutterEngineManager INSTANCE = new SJFlutterEngineManager();
    private FlutterEngineGroup multipleEngineGroup;
    private FlutterEngine singleEngine;
    private boolean useSharedEngine = "SharedEngine".equals(System.getenv("SJ_ROUTER_ENGINE_MODE"));

    private SJFlutterEngineManager() {
    }

    public static SJFlutterEngineManager shared() {
        return INSTANCE;
    }

    @UiThread
    public boolean useSharedEngine() {
        return useSharedEngine;
    }

    @UiThread
    public void setUseSharedEngine(boolean useSharedEngine) {
        this.useSharedEngine = useSharedEngine;
    }

    public boolean isSharedEngine(FlutterEngine engine) {
        return engine != null && engine == singleEngine;
    }

    @UiThread
    @NonNull
    public FlutterEngine makeEngine(@NonNull Context context) {
        return makeEngine(context, "/");
    }

    @UiThread
    @NonNull
    public FlutterEngine makeEngine(@NonNull Context context, @NonNull String initialRoute) {
        Context application = context.getApplicationContext();
        if (multipleEngineGroup == null) {
            multipleEngineGroup = new FlutterEngineGroup(application);
        }
        return multipleEngineGroup.createAndRunEngine(new FlutterEngineGroup.Options(application)
                .setInitialRoute(initialRoute)
                .setAutomaticallyRegisterPlugins(false));
    }

    @UiThread
    @NonNull
    public FlutterEngine sharedEngine(@NonNull Context context) {
        if (singleEngine != null) {
            return singleEngine;
        }
        FlutterEngine engine = new FlutterEngine(context.getApplicationContext(), null, false);
        try {
            engine.getNavigationChannel().setInitialRoute("/");
            engine.getDartExecutor().executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault());
            Context application = context.getApplicationContext();
            if (application instanceof Application) {
                new SJSharedEngineLifecycle((Application) application, engine);
            }
            engine.addEngineLifecycleListener(new FlutterEngine.EngineLifecycleListener() {
                @Override
                public void onPreEngineRestart() {
                }

                @Override
                public void onEngineWillDestroy() {
                    if (singleEngine == engine) {
                        singleEngine = null;
                    }
                }
            });
            singleEngine = engine;
            return engine;
        } catch (RuntimeException | Error failure) {
            engine.destroy();
            throw failure;
        }
    }
}
