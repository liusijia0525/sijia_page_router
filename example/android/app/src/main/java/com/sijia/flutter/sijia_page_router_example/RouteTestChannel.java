package com.sijia.flutter.sijia_page_router_example;

import android.app.Activity;
import android.app.Application;
import android.content.Intent;
import android.os.Bundle;
import android.os.Debug;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogUtils;
import android.view.View;

import androidx.annotation.NonNull;
import androidx.fragment.app.Fragment;
import androidx.fragment.app.FragmentActivity;
import androidx.fragment.app.FragmentManager;

import com.sijia.flutter.sijia_invoke.SJInvokePlugin;
import com.sijia.flutter.sijia_invoke.method_channel.SJMethodChannel;
import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.SJFlutterEngineManager;
import com.sijia.flutter.sijia_page_router.page.SJFlutterActivity;
import com.sijia.flutter.sijia_page_router.page.SJFlutterFragment;
import com.sijia.flutter.sijia_page_router.page.SJFlutterNavigator;
import com.sijia.flutter.sijia_page_router.page.SJBaseFlutterPage;
import com.sijia.flutter.sijia_page_router_example.router.page.MyFlutterFragmentActivity;
import com.sijia.flutter.sijia_page_router_example.router.PageRouter;
import com.sijia.flutter.sijia_page_router.page.SJBasePage;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.lang.ref.WeakReference;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.WeakHashMap;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.android.FlutterView;
import io.flutter.plugin.common.MethodChannel;

/** Android-only test observations. Activity, Fragment and engine histories are weak. */
public final class RouteTestChannel extends SJMethodChannel {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "SJRouteHost";
    private static final String CHANNEL = "sijia_page_router_example/host";
    private static RouteTestChannel instance;

    static void initialize(Application application) {
        if (instance == null) {
            instance = new RouteTestChannel(application);
        }
    }

    static RouteTestChannel shared() {
        if (instance == null) {
            throw new IllegalStateException("MyApplication has not initialized the example host.");
        }
        return instance;
    }

    private static final class ControllerRecord {
        final WeakReference<SJBasePage> page;
        final int identity;
        final String pageId;
        final String className;
        final Map<String, Integer> lifecycle = new LinkedHashMap<>();
        boolean nativeVisible;
        boolean nativeCreated;
        boolean nativeDestroyed;

        ControllerRecord(SJBasePage page) {
            this.page = new WeakReference<>(page);
            identity = System.identityHashCode(page);
            pageId = page.getPageId();
            className = page.getClass().getSimpleName();
        }
    }

    private static final class EngineRecord {
        final WeakReference<FlutterEngine> engine;
        final String pageId;
        final String engineId;
        final Map request;
        final Map<String, Integer> dartLifecycle = new LinkedHashMap<>();
        int destroyCount;

        EngineRecord(FlutterEngine engine, SJBasePage page) {
            this.engine = new WeakReference<>(engine);
            pageId = page.getPageId();
            engineId = Long.toString(engine.getEngineId());
            request = new LinkedHashMap(page.getPageRouteRequest().toMap());
        }
    }

    private final Handler main = new Handler(Looper.getMainLooper());
    private final String sessionId = UUID.randomUUID().toString();
    private final File sessionDirectory;
    private final List<ControllerRecord> controllers = new ArrayList<>();
    private final List<EngineRecord> engines = new ArrayList<>();
    private final List<Map<String, Object>> sessionFailures = new ArrayList<>();
    private final List<Map<String, Object>> nativeEvents = new ArrayList<>();
    private final List<Map<String, Object>> dartEvents = new ArrayList<>();
    private final WeakHashMap<FragmentActivity, Boolean> watchedActivities = new WeakHashMap<>();
    private boolean autoRunIssued;
    private int stressCycles = 30;
    private int startDelayMillis = 3000;
    private String autoRunCase = "";
    private int eventCount;
    private int reportCount;

    private RouteTestChannel(Application application) {
        super(CHANNEL);
        File externalFiles = application.getExternalFilesDir(null);
        if (externalFiles == null) {
            throw new IllegalStateException("Application external files directory is unavailable; test reports cannot be exported.");
        }
        File exportRoot = new File(externalFiles, "route-tests");
        exportPreviousSessions(new File(application.getFilesDir(), "route-tests"), exportRoot);
        sessionDirectory = new File(exportRoot, sessionId);
        if (!sessionDirectory.mkdirs() && !sessionDirectory.isDirectory()) {
            throw new IllegalStateException("Cannot create " + sessionDirectory);
        }
        application.registerActivityLifecycleCallbacks(new Application.ActivityLifecycleCallbacks() {
            @Override public void onActivityCreated(Activity activity, Bundle state) { activityEvent(activity, "create"); }
            @Override public void onActivityStarted(Activity activity) { activityEvent(activity, "start"); }
            @Override public void onActivityResumed(Activity activity) {
                activityEvent(activity, "resume");
            }
            @Override public void onActivityPaused(Activity activity) { activityEvent(activity, "pause"); }
            @Override public void onActivityStopped(Activity activity) { activityEvent(activity, "stop"); }
            @Override public void onActivitySaveInstanceState(Activity activity, Bundle state) { activityEvent(activity, "saveState"); }
            @Override public void onActivityDestroyed(Activity activity) { activityEvent(activity, "destroy"); }
        });
        log("session=" + sessionId + " directory=" + sessionDirectory.getAbsolutePath());
    }

    /** Exports only this fixture's UUID sessions and known result filenames. */
    private static void exportPreviousSessions(File internalRoot, File externalRoot) {
        File[] sessions = internalRoot.listFiles();
        if (sessions == null) return;
        try {
            File canonicalRoot = internalRoot.getCanonicalFile();
            for (File session : sessions) {
                if (!session.isDirectory() || !session.getName().matches("[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")
                        || !canonicalRoot.equals(session.getCanonicalFile().getParentFile())) continue;
                File[] files = session.listFiles();
                if (files == null) continue;
                File destinationDirectory = new File(externalRoot, session.getName());
                for (File source : files) {
                    String name = source.getName();
                    if (!("events.jsonl".equals(name) || name.matches("report-[0-9]+\\.json")) || !source.isFile()
                            || !session.getCanonicalFile().equals(source.getCanonicalFile().getParentFile())) continue;
                    if (!destinationDirectory.mkdirs() && !destinationDirectory.isDirectory()) {
                        throw new IllegalStateException("Cannot create export directory " + destinationDirectory);
                    }
                    File destination = new File(destinationDirectory, name);
                    if (!destination.exists()) {
                        File temporary = new File(destinationDirectory, name + ".exporting");
                        try (FileInputStream input = new FileInputStream(source);
                             FileOutputStream output = new FileOutputStream(temporary)) {
                            byte[] buffer = new byte[32768];
                            int count;
                            while ((count = input.read(buffer)) != -1) output.write(buffer, 0, count);
                        }
                        if (!temporary.renameTo(destination)) throw new IllegalStateException("Cannot complete export " + destination);
                    }
                    log("EXPORT path=" + destination.getAbsolutePath());
                }
            }
        } catch (Exception error) {
            throw new IllegalStateException("Cannot export prior route test reports", error);
        }
    }

    void trackPage(SJBasePage page) {
        record(page);
    }

    private ControllerRecord record(SJBasePage page) {
        for (ControllerRecord item : controllers) {
            if (item.page.get() == page) {
                return item;
            }
        }
        ControllerRecord record = new ControllerRecord(page);
        controllers.add(record);
        return record;
    }

    private EngineRecord trackEngine(FlutterEngine engine, SJBasePage page) {
        EngineRecord current = liveEngine(page.getPageId());
        if (current != null && current.engine.get() == engine) {
            return current;
        }
        EngineRecord record = new EngineRecord(engine, page);
        engines.add(record);
        engine.addEngineLifecycleListener(new FlutterEngine.EngineLifecycleListener() {
            @Override public void onPreEngineRestart() { event("android.engine.restart", map("engineId", record.engineId, "pageId", record.pageId)); }
            @Override public void onEngineWillDestroy() {
                record.destroyCount++;
                event("android.engine.destroy", map("engineId", record.engineId, "pageId", record.pageId, "count", record.destroyCount));
            }
        });
        event("android.engine.create", map("engineId", record.engineId, "pageId", record.pageId));
        return record;
    }

    void runAgain(SJBasePage page) {
        EngineRecord record = liveEngine(page.getPageId());
        FlutterEngine engine = record == null ? null : record.engine.get();
        if (engine != null) {
            SJInvokePlugin.invokeFlutterEngine(engine, CHANNEL, "runTests", map("stressCycles", stressCycles), null);
        }
    }

    @Override
    public void onMethodCall(String method, Map arguments, @NonNull MethodChannel.Result result) {
        try {
            if ("bootstrap".equals(method)) {
                bootstrap(arguments.get("pageId"), result);
                return;
            }
            EngineRecord record = findEngineRecord(arguments.get("pageId"), arguments.get("instanceId"));
            if (record == null) {
                result.error("page_not_registered", "No engine is registered for this page instance.", arguments.get("pageId"));
                return;
            }
            Map<String, Object> args = payload(arguments.get("payload"));
            if ("diagnostic".equals(method)) {
                String action = String.valueOf(args.get("action"));
                switch (action) {
                    case "collect": method = "forceGc"; break;
                    case "checkpoint": method = "recordCheckpoint"; break;
                    case "recreateTop": method = "recreateCurrent"; break;
                    case "restoreFragmentState": method = "restoreFragmentSavedState"; break;
                    case "fragmentHide": case "fragmentShow": case "fragmentDetach": case "fragmentAttach":
                        method = "fragmentAction";
                        args = new LinkedHashMap<>(args);
                        args.put("action", action.substring("fragment".length()).toLowerCase(java.util.Locale.ROOT));
                        break;
                    default: throw new IllegalArgumentException("Unknown diagnostic: " + action);
                }
            }
            switch (method) {
                case "snapshot": result.success(snapshot()); return;
                case "recordEvent": {
                    Map<String, Object> entry = args;
                    appendEvent(entry);
                    Object name = entry.get("event");
                    if ("check".equals(name) && Boolean.FALSE.equals(entry.get("passed"))) sessionFailures.add(new LinkedHashMap<>(entry));
                    // Keep only sparse, actual delivery observations in memory. Every
                    // recordEvent still streams to disk, including individual checks.
                    if (name instanceof String && (((String) name).startsWith("lifecycle.") || "page.firstFrame".equals(name))) {
                        dartEvents.add(new LinkedHashMap<>(entry));
                    }
                    if (name instanceof String && ((String) name).startsWith("lifecycle.")) increment(record.dartLifecycle, (String) name);
                    result.success(null);
                    return;
                }
                case "finish": {
                    String reportName = "report-" + (++reportCount) + ".json";
                    File report = new File(sessionDirectory, reportName);
                    if (!report.createNewFile()) throw new IllegalStateException("Report already exists: " + report);
                    writeJson(report, args);
                    log("REPORT path=" + report.getAbsolutePath());
                    result.success(map("reportPath", report.getAbsolutePath()));
                    return;
                }
                case "forceGc": {
                    Runtime.getRuntime().gc();
                    System.runFinalization();
                    main.postDelayed(() -> {
                        Runtime.getRuntime().gc();
                        // Let concurrent collection complete before reading weak references again.
                        main.postDelayed(() -> {
                            Map<String, Object> value = snapshot();
                            value.put("pssKb", Debug.getPss());
                            value.put("javaTotalBytes", Runtime.getRuntime().totalMemory());
                            value.put("javaFreeBytes", Runtime.getRuntime().freeMemory());
                            value.put("nativeAllocatedBytes", Debug.getNativeHeapAllocatedSize());
                            result.success(value);
                        }, 150);
                    }, 150);
                    return;
                }
                case "recreateCurrent":
                case "recreate": {
                    Activity activity = targetActivity(args);
                    String id = activity instanceof SJBasePage ? ((SJBasePage) activity).getPageId() : "";
                    WeakReference<Activity> weak = new WeakReference<>(activity);
                    result.success(map("accepted", true, "activityId", id));
                    main.postDelayed(() -> {
                        Activity current = weak.get();
                        if (current != null && !current.isFinishing()) current.recreate();
                    }, 80);
                    return;
                }
                case "fragmentAction": result.success(fragmentAction(args)); return;
                case "restoreFragmentSavedState": restoreFragmentSavedState(args, result); return;
                case "recordCheckpoint": {
                    Map<String, Object> state = memoryCheckpoint(args);
                    event("android.checkpoint", state);
                    log("CHECKPOINT " + new JSONObject(state));
                    result.success(state);
                    return;
                }
                default: result.notImplemented();
            }
        } catch (Exception error) {
            log("ERROR method=" + method + " " + error);
            result.error("android_example_host_error", error.toString(), null);
        }
    }

    private void bootstrap(Object requestedPageId, MethodChannel.Result result) {
        String pageId = requestedPageId instanceof String ? (String) requestedPageId : "";
        SJBasePage page = SJPageManager.getPage(pageId);
        FlutterEngine engine = page == null ? null : SJPageManager.engine(page.getPageId());
        if (page == null || page.getPageRouteRequest() == null || engine == null) {
            result.error("page_not_registered", "No Flutter page is registered for this engine.", pageId);
            return;
        }
        trackPage(page);
        EngineRecord record = trackEngine(engine, page);
        boolean run = false;
        if (page instanceof MyMainActivity && !autoRunIssued) {
            Intent intent = ((MyMainActivity) page).getIntent();
            run = intent.getBooleanExtra("SJ_ROUTER_AUTORUN", false);
            stressCycles = Math.max(1, Math.min(200, intent.getIntExtra("SJ_ROUTER_STRESS_CYCLES", 30)));
            startDelayMillis = Math.max(0, Math.min(60000, intent.getIntExtra("SJ_ROUTER_START_DELAY_MS", 3000)));
            autoRunCase = intent.getStringExtra("SJ_ROUTER_AUTORUN_CASE");
            if (autoRunCase == null) autoRunCase = "";
            autoRunIssued = run;
        }
        result.success(map("pageId", record.pageId, "instanceId", record.engineId, "pageRouteRequest", record.request,
                "nativeRouting", true, "autoRun", run, "platform", "android", "stressCycles", stressCycles,
                "startDelayMillis", startDelayMillis, "sessionId", sessionId,
                "autoRunCase", autoRunCase,
                "reportDirectory", sessionDirectory.getAbsolutePath(),
                "exportDirectory", sessionDirectory.getParentFile().getAbsolutePath()));
    }

    private EngineRecord findEngineRecord(Object pageId, Object instanceId) {
        for (int i = engines.size() - 1; i >= 0; i--) {
            EngineRecord record = engines.get(i);
            // Recreated hosts can share a page ID. Late lifecycle messages belong to their original engine.
            if (record.pageId.equals(pageId) && record.engineId.equals(instanceId)) return record;
        }
        return null;
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> payload(Object value) {
        if (value == null) return Collections.emptyMap();
        if (!(value instanceof Map)) throw new IllegalArgumentException("Expected a map payload");
        return (Map<String, Object>) value;
    }

    void watchFragments(FragmentActivity activity) {
        if (watchedActivities.put(activity, true) != null) return;
        activity.getSupportFragmentManager().registerFragmentLifecycleCallbacks(new FragmentManager.FragmentLifecycleCallbacks() {
            @Override public void onFragmentCreated(@NonNull FragmentManager manager, @NonNull Fragment fragment, Bundle state) { fragmentEvent(fragment, "create"); }
            @Override public void onFragmentViewCreated(@NonNull FragmentManager manager, @NonNull Fragment fragment, @NonNull View view, Bundle state) { fragmentEvent(fragment, "viewCreate"); }
            @Override public void onFragmentResumed(@NonNull FragmentManager manager, @NonNull Fragment fragment) { fragmentEvent(fragment, "resume"); }
            @Override public void onFragmentPaused(@NonNull FragmentManager manager, @NonNull Fragment fragment) { fragmentEvent(fragment, "pause"); }
            @Override public void onFragmentViewDestroyed(@NonNull FragmentManager manager, @NonNull Fragment fragment) { fragmentEvent(fragment, "viewDestroy"); }
            @Override public void onFragmentDestroyed(@NonNull FragmentManager manager, @NonNull Fragment fragment) { fragmentEvent(fragment, "destroy"); }
            @Override public void onFragmentDetached(@NonNull FragmentManager manager, @NonNull Fragment fragment) { fragmentEvent(fragment, "detach"); }
        }, true);
    }

    private void activityEvent(Activity activity, String name) {
        if (activity instanceof SJBasePage) nativeEvent((SJBasePage) activity, "activity." + name,
                map("changingConfigurations", activity.isChangingConfigurations(), "finishing", activity.isFinishing()));
    }

    private void fragmentEvent(Fragment fragment, String name) {
        if (fragment instanceof SJBasePage) nativeEvent((SJBasePage) fragment, "fragment." + name,
                map("hidden", fragment.isHidden(), "userVisibleHint", fragment.getUserVisibleHint()));
    }

    void nativeEvent(SJBasePage page, String name, Map<String, Object> details) {
        ControllerRecord record = record(page);
        increment(record.lifecycle, name);
        Map<String, Object> data = map("pageId", record.pageId, "identity", record.identity, "className", record.className);
        data.putAll(details);
        event("android." + name, data);
        observeNativeLifecycle(page, record, name);
    }

    /** Derives expected visibility from actual platform callbacks, independently
     * of the production plugin and the events received by Dart. */
    private void observeNativeLifecycle(SJBasePage page, ControllerRecord record, String callback) {
        boolean activity = page instanceof Activity;
        String prefix = activity ? "android.activity." : "android.fragment.";
        if (callback.endsWith(".create") && !record.nativeCreated) {
            record.nativeCreated = true;
            addNativeState(page, record, prefix + "create", callback);
        }
        boolean visibilityCallback = callback.endsWith(".resume") || callback.endsWith(".hidden") || callback.endsWith(".hint");
        boolean disappearing = callback.endsWith(".pause") || callback.endsWith(".viewDestroy")
                || callback.endsWith(".detach") || callback.endsWith(".destroy");
        if (visibilityCallback || disappearing) {
            boolean visible = !disappearing;
            if (visible && page instanceof Fragment) {
                Fragment fragment = (Fragment) page;
                visible = fragment.isResumed() && !fragment.isHidden() && fragment.getUserVisibleHint() && fragment.getView() != null;
            }
            if (record.nativeVisible != visible) {
                record.nativeVisible = visible;
                addNativeState(page, record, prefix + (visible ? "appear" : "disappear"), callback);
            }
        }
        if (callback.endsWith(".destroy") && !record.nativeDestroyed) {
            record.nativeDestroyed = true;
            addNativeState(page, record, prefix + "destroy", callback);
        }
    }

    private void addNativeState(SJBasePage page, ControllerRecord record, String name, String callback) {
        SJPageRouteRequest request = page.getPageRouteRequest();
        boolean flutter = page instanceof SJFlutterActivity || page instanceof SJFlutterFragment;
        Map<String, Object> entry = map("event", name, "pageId", record.pageId, "identity", record.identity,
                "className", record.className, "sourceCallback", callback, "uptimeMillis", SystemClock.uptimeMillis(),
                "url", request == null ? "" : request.getUrl(), "kind", flutter ? "flutter" : "native");
        nativeEvents.add(entry);
    }

    private void restoreFragmentSavedState(Map<String, Object> args, MethodChannel.Result result) {
        String id = String.valueOf(args.get("pageId"));
        SJBasePage page = SJPageManager.getPage(id);
        if (!(page instanceof RouterFlutterFragment)) {
            throw new IllegalArgumentException("Not a Flutter Fragment page: " + id);
        }
        RouterFlutterFragment fragment = (RouterFlutterFragment) page;
        Activity activity = fragment.requireActivity();
        Fragment.SavedState state = fragment.getParentFragmentManager().saveFragmentInstanceState(fragment);
        if (state == null) throw new IllegalStateException("No Fragment.SavedState for " + id);
        Intent intent = new Intent(activity, RouterFragmentActivity.class);
        intent.putExtra(RouterFragmentActivity.INITIAL_FRAGMENT_STATE, state);
        WeakReference<Activity> weak = new WeakReference<>(activity);
        result.success(map("accepted", true, "pageId", id, "savedStateOnly", true,
                "activityRequestSupplied", intent.hasExtra(SJBasePage.INTENT_PAGE_ROUTE_REQUEST)));
        main.postDelayed(() -> {
            Activity previous = weak.get();
            if (previous != null && !previous.isFinishing()) {
                previous.startActivity(intent);
                previous.finish();
                event("android.fragment.restoreSavedState", map("pageId", id));
            }
        }, 80);
    }

    private Object fragmentAction(Map<String, Object> args) {
        String id = String.valueOf(args.get("pageId"));
        SJBasePage page = SJPageManager.getPage(id);
        if (!(page instanceof Fragment)) throw new IllegalArgumentException("Not a Fragment page: " + id);
        Fragment fragment = (Fragment) page;
        String action = String.valueOf(args.get("action"));
        switch (action) {
            case "hide": fragment.getParentFragmentManager().beginTransaction().hide(fragment).commitNow(); break;
            case "show": fragment.getParentFragmentManager().beginTransaction().show(fragment).commitNow(); break;
            case "detach": fragment.getParentFragmentManager().beginTransaction().detach(fragment).commitNow(); break;
            case "attach": fragment.getParentFragmentManager().beginTransaction().attach(fragment).commitNow(); break;
            case "hintFalse": fragment.setUserVisibleHint(false); break;
            case "hintTrue": fragment.setUserVisibleHint(true); break;
            default: throw new IllegalArgumentException("Unknown Fragment action: " + action);
        }
        return snapshot();
    }

    private Activity targetActivity(Map<String, Object> args) {
        Object id = args.get("pageId");
        SJBasePage page = id instanceof String ? SJPageManager.getPage((String) id) : null;
        Activity activity = page instanceof Activity ? (Activity) page
                : page instanceof Fragment ? ((Fragment) page).getActivity() : PageRouter.shared().currentActivity();
        if (activity == null) throw new IllegalArgumentException("No target Activity: " + id);
        return activity;
    }

    Map<String, Object> snapshot() {
        List<Map<String, Object>> pages = new ArrayList<>();
        List<String> managerPageIds = new ArrayList<>();
        List<Map<String, Object>> fragmentStates = new ArrayList<>();
        for (SJBasePage page : SJPageManager.getAllPages()) {
            SJPageRouteRequest request = page.getPageRouteRequest();
            managerPageIds.add(page.getPageId());
            boolean flutter = page instanceof SJFlutterActivity || page instanceof SJFlutterFragment;
            if (flutter && SJPageManager.engine(page.getPageId()) != null) {
                trackEngine(SJPageManager.engine(page.getPageId()), page);
            }
            SJFlutterNavigator navigator = flutter ? ((SJBaseFlutterPage) page).getFlutterNavigator() : null;
            Map<String, Object> row = map("pageId", page.getPageId(), "url", request == null ? "" : request.getUrl(),
                    "kind", flutter ? "flutter" : "native", "className", page.getClass().getSimpleName(),
                    "routes", navigator == null ? Collections.emptyList() : navigator.getFlutterRouteList(),
                    "request", request == null ? Collections.emptyMap() : request.toMap(),
                    "routesSource", "Android SJFlutterNavigator");
            pages.add(row);
            if (page instanceof Fragment) {
                Fragment fragment = (Fragment) page;
                fragmentStates.add(map("pageId", page.getPageId(), "className", page.getClass().getSimpleName(),
                        "resumed", fragment.isResumed(), "hidden", fragment.isHidden(), "userVisibleHint", fragment.getUserVisibleHint(),
                        "attached", fragment.isAdded(), "hasView", fragment.getView() != null,
                        "request", request == null ? Collections.emptyMap() : request.toMap()));
            }
        }
        Set<String> engineIds = new LinkedHashSet<>(), engineAlive = new LinkedHashSet<>();
        Set<FlutterEngine> engineInstances = Collections.newSetFromMap(new java.util.IdentityHashMap<>());
        List<String> sharedPageIds = new ArrayList<>();
        String sharedOwnerId = "";
        boolean sharedDisplayingUI = false;
        List<Map<String, Object>> engineRecords = new ArrayList<>();
        int destroyed = 0;
        for (EngineRecord engine : engines) {
            boolean alive = engine.engine.get() != null;
            if (alive) engineAlive.add(engine.pageId);
            FlutterEngine actual = engine.engine.get();
            if (alive && engine.destroyCount == 0 && SJPageManager.engine(engine.pageId) == actual) {
                engineIds.add(engine.pageId);
                engineInstances.add(actual);
                if (SJFlutterEngineManager.shared().isSharedEngine(actual)) {
                    sharedPageIds.add(engine.pageId);
                    SJBasePage page = SJPageManager.getPage(engine.pageId);
                    View root = page instanceof Activity ? ((Activity) page).getWindow().getDecorView()
                            : page instanceof Fragment ? ((Fragment) page).getView() : null;
                    int viewId = page instanceof Fragment ? io.flutter.embedding.android.FlutterFragment.FLUTTER_VIEW_ID
                            : io.flutter.embedding.android.FlutterActivity.FLUTTER_VIEW_ID;
                    FlutterView view = root == null ? null : root.findViewById(viewId);
                    if (view != null && view.getAttachedFlutterEngine() == actual) {
                        sharedOwnerId = engine.pageId;
                        sharedDisplayingUI = actual.getRenderer().isDisplayingFlutterUi();
                    }
                }
            }
            if (engine.destroyCount > 0) destroyed++;
            engineRecords.add(map("pageId", engine.pageId, "engineId", engine.engineId,
                    "destroyCount", engine.destroyCount, "alive", alive, "dartLifecycle", new LinkedHashMap<>(engine.dartLifecycle)));
        }
        Set<String> controllerIds = new LinkedHashSet<>();
        List<Integer> activityAlive = new ArrayList<>(), fragmentAlive = new ArrayList<>();
        List<Map<String, Object>> controllerRecords = new ArrayList<>();
        for (ControllerRecord controller : controllers) {
            SJBasePage page = controller.page.get();
            if (page != null) {
                controllerIds.add(controller.pageId);
                if (page instanceof Activity) activityAlive.add(controller.identity);
                if (page instanceof Fragment) fragmentAlive.add(controller.identity);
            }
            controllerRecords.add(map("pageId", controller.pageId, "identity", controller.identity, "className", controller.className,
                    "alive", page != null, "lifecycle", new LinkedHashMap<>(controller.lifecycle)));
        }
        Activity top = PageRouter.shared().currentActivity();
        SJBasePage visible = top instanceof SJBasePage ? (SJBasePage) top : null;
        if (top instanceof MyFlutterFragmentActivity && ((MyFlutterFragmentActivity) top).pageFragment() != null) {
            visible = ((MyFlutterFragmentActivity) top).pageFragment();
        } else if (top instanceof RouterNativeFragmentActivity && ((RouterNativeFragmentActivity) top).pageFragment() != null) {
            visible = ((RouterNativeFragmentActivity) top).pageFragment();
        }
        return map("platform", "android", "sessionId", sessionId, "pages", pages, "engineIds", new ArrayList<>(engineIds),
                "engineAliveIds", new ArrayList<>(engineAlive), "controllerAliveIds", new ArrayList<>(controllerIds),
                "activityAliveIds", activityAlive, "fragmentAliveIds", fragmentAlive,
                "topId", visible == null ? "" : visible.getPageId(), "isTransitioning", false,
                "managerPageIds", managerPageIds, "nativeEvents", new ArrayList<>(nativeEvents), "dartEvents", new ArrayList<>(dartEvents),
                "sessionFailures", new ArrayList<>(sessionFailures), "fragmentStates", fragmentStates,
                "engineRecords", engineRecords, "controllerRecords", controllerRecords,
                "engineInstanceCount", engineInstances.size(), "sharedEnginePageIds", sharedPageIds,
                "sharedEngineOwnerId", sharedOwnerId, "sharedEngineDisplayingUI", sharedDisplayingUI,
                "engineCreated", engines.size(), "engineDestroyed", destroyed, "engineActive", engineIds.size());
    }

    private EngineRecord liveEngine(String pageId) {
        for (int i = engines.size() - 1; i >= 0; i--) {
            EngineRecord record = engines.get(i);
            if (record.pageId.equals(pageId) && record.destroyCount == 0 && record.engine.get() != null) return record;
        }
        return null;
    }

    private Map<String, Object> memoryCheckpoint(Map<String, Object> args) {
        Runtime runtime = Runtime.getRuntime();
        Map<String, Object> state = map("label", args.get("label"), "pssKb", Debug.getPss(),
                "javaTotalBytes", runtime.totalMemory(), "javaFreeBytes", runtime.freeMemory(),
                "nativeAllocatedBytes", Debug.getNativeHeapAllocatedSize(), "snapshot", snapshot());
        return state;
    }

    void event(String name, Map<String, Object> details) {
        Map<String, Object> entry = map("event", name, "source", "android", "uptimeMillis", SystemClock.uptimeMillis());
        entry.putAll(details);
        try { appendEvent(entry); } catch (Exception error) { log("ERROR event write: " + error); }
        log(name + " " + details);
    }

    private void appendEvent(Map<String, Object> entry) throws Exception {
        if (eventCount >= 20000) throw new IllegalStateException("This session reached its 20000 event limit.");
        File file = new File(sessionDirectory, "events.jsonl");
        try (FileOutputStream output = new FileOutputStream(file, true)) {
            output.write((new JSONObject(entry).toString() + "\n").getBytes(StandardCharsets.UTF_8));
        }
        eventCount++;
    }

    private static void writeJson(File file, Object value) throws Exception {
        Object json = value instanceof Map ? new JSONObject((Map) value) : value instanceof List ? new JSONArray((List) value) : JSONObject.wrap(value);
        try (FileOutputStream output = new FileOutputStream(file, false)) {
            output.write(String.valueOf(json).getBytes(StandardCharsets.UTF_8));
        }
    }

    static Map<String, Object> map(Object... pairs) {
        Map<String, Object> value = new LinkedHashMap<>();
        for (int i = 0; i < pairs.length; i += 2) value.put((String) pairs[i], pairs[i + 1]);
        return value;
    }

    private static void increment(Map<String, Integer> counts, String name) {
        counts.put(name, counts.containsKey(name) ? counts.get(name) + 1 : 1);
    }

    private static void log(String text) {
        SJLogUtils.i(text, "", TAG, TAG1, "", "");
    }
}
