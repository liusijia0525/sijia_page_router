package com.sijia.flutter.sijia_page_router.page;

import android.app.Activity;
import android.content.Context;
import android.os.Bundle;

import androidx.annotation.CallSuper;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.SJFlutterEngineManager;
import com.sijia.flutter.sijia_page_router.SJPageRoutePlugin;
import com.sijia.flutter.sijia_page_router.SJSharedEngineBinding;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import java.util.Map;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.android.FlutterView;
import io.flutter.embedding.android.RenderMode;
import io.flutter.embedding.android.TransparencyMode;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.platform.PlatformPlugin;
import io.flutter.plugin.view.SensitiveContentPlugin;

abstract public class SJFlutterActivity extends FlutterActivity implements SJBaseFlutterPage {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "SJFlutterActivity";

    /**
     * Log
     */
    private int mPid;
    private int mTid;
    private int mHashCode;

    /**
     * Page
     */
    private final SJSavedPageState mSavedPageState = new SJSavedPageState();

    /**
     * 是否在顶层
     */
    private boolean mPageVisible;

    /**
     * Flutter
     */
    private FlutterEngine mEngine;
    private boolean mEngineAttached;
    private boolean mDeferEngineDestruction;
    private SJSharedEngineBinding mSharedEngineBinding;

    /**
     * Flutter Navigator
     */
    private SJFlutterNavigator mFlutterNavigator;

    /**
     * 创建引擎
     */
    abstract public FlutterEngine createFlutterEngine(@NonNull Context context);

    /**
     * 共享引擎
     */
    public boolean useSharedEngine() {
        return SJFlutterEngineManager.shared().isSharedEngine(mEngine);
    }

    public void attachSharedEngine() {
        if (!useSharedEngine()) {
            return;
        }
        if (mSharedEngineBinding == null) {
            FlutterView view = findViewById(FLUTTER_VIEW_ID);
            if (view == null) {
                return;
            }
            mSharedEngineBinding = new SJSharedEngineBinding(this, getLifecycle(), mEngine, view, this);
        }
        mSharedEngineBinding.resume();
    }

    public void detachSharedEngine() {
        if (mSharedEngineBinding != null) {
            mSharedEngineBinding.detachFromFlutterEngine();
        }
    }

    /**
     * Flutter 页面路由插件
     */
    public synchronized SJPageRoutePlugin getPageRoutePlugin() {
        return mEngineAttached && mEngine != null ? (SJPageRoutePlugin) mEngine.getPlugins().get(SJPageRoutePlugin.class) : null;
    }

    @NonNull
    @Override
    public synchronized TransparencyMode getTransparencyMode() {
        return TransparencyMode.transparent;
    }

    @NonNull
    @Override
    public synchronized RenderMode getRenderMode() {
        return RenderMode.texture;
    }

    @NonNull
    @Override
    public FlutterEngine provideFlutterEngine(@NonNull Context context) {
        if (mEngine == null) {
            mEngine = createFlutterEngine(context);
        }
        return mEngine;
    }

    @Override
    public synchronized void configureFlutterEngine(@NonNull FlutterEngine engine) {
        mEngine = engine;
        mEngineAttached = true;
    }

    @Override
    public synchronized void cleanUpFlutterEngine(@NonNull FlutterEngine engine) {
        mEngineAttached = false;
        super.cleanUpFlutterEngine(engine);
    }

    @Override
    public final boolean shouldDestroyEngineWithHost() {
        return !useSharedEngine() && !mDeferEngineDestruction && shouldDestroyPageEngine();
    }

    @Override
    public boolean shouldAttachEngineToActivity() {
        return !useSharedEngine() && super.shouldAttachEngineToActivity();
    }

    @Override
    public boolean attachToEngineAutomatically() {
        return !useSharedEngine() && super.attachToEngineAutomatically();
    }

    @Override
    public boolean shouldDispatchAppLifecycleState() {
        return !useSharedEngine() && super.shouldDispatchAppLifecycleState();
    }

    @Nullable
    @Override
    public PlatformPlugin providePlatformPlugin(@Nullable Activity activity, @NonNull FlutterEngine engine) {
        return SJFlutterEngineManager.shared().isSharedEngine(engine) ? null : super.providePlatformPlugin(activity, engine);
    }

    @Nullable
    @Override
    public SensitiveContentPlugin provideSensitiveContentPlugin(@Nullable Activity activity, @NonNull FlutterEngine engine) {
        return SJFlutterEngineManager.shared().isSharedEngine(engine) ? null : super.provideSensitiveContentPlugin(activity, engine);
    }

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        getPageId();
        mSavedPageState.save(outState);
        super.onSaveInstanceState(outState);
    }

    /**
     * 所有权策略扩展点。SDK 的最终决策必须保留销毁确认期间的保活保护。
     */
    protected boolean shouldDestroyPageEngine() {
        // 本基类创建的引擎默认随页面销毁；缓存引擎默认保留，并尊重 SDK 的显式开关。
        return getIntent().getBooleanExtra("destroy_engine_with_activity", getCachedEngineId() == null);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        mDeferEngineDestruction = false;
        mPid = android.os.Process.myPid();
        mTid = android.os.Process.myTid();
        mHashCode = System.identityHashCode(this);
        SJPageRouteLog.d("onCreate(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        mSavedPageState.restore(savedInstanceState, null);

        // Page pageRouteRequest
        if (mSavedPageState.request() == null) {
            getIntent().setExtrasClassLoader(SJPageRouteRequest.class.getClassLoader());
            setPageRouteRequest(getIntent().getParcelableExtra(INTENT_PAGE_ROUTE_REQUEST));
        }

        // 引擎启动时就能通过恢复后的 ID 找到页面请求。
        SJPageManager.addPage(this);

        // Super
        super.onCreate(savedInstanceState);

        // 子类可能自行配置引擎且不调用 super.configureFlutterEngine。
        mEngine = getFlutterEngine();
        mEngineAttached = true;

        // Plugin onCreate
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        if (plugin != null) {
            mFlutterNavigator = plugin.onHostAttached(getPageId(), mEngine);
            plugin.onCreate(getPageId(), getPageRouteRequest());
        }
    }

    @Override
    protected void onDestroy() {
        SJPageRouteLog.d("onDestroy(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        // 先按序发出消失，再保留当前引擎等待这一轮 Dart 的销毁确认。
        updatePageVisibility(false);
        String pageId = getPageId();
        FlutterEngine engine = mEngine;
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        boolean retainPage = useSharedEngine() && (isChangingConfigurations() || SJPageManager.getPage(pageId) != this);
        if (plugin != null && retainPage && isChangingConfigurations()) {
            plugin.retainSharedPage(pageId);
        }
        mDeferEngineDestruction = plugin != null && !retainPage && plugin.onDestroy(pageId, engine, getCachedEngineId(), !useSharedEngine() && shouldDestroyPageEngine());

        //
        detachSharedEngine();

        try {
            // SDK 正常解绑 View/Activity；有销毁确认时由插件在解绑后回收引擎。
            super.onDestroy();
        } finally {
            SJPageManager.removePage(this);
            onEngineDetached(pageId, engine, plugin);
        }
    }

    @Override
    public void detachFromFlutterEngine() {
        updatePageVisibility(false);
        String pageId = getPageId();
        FlutterEngine engine = mEngine;
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        try {
            // SDK 主动解除绑定时，仍完成原有解绑并清理本宿主引用。
            super.detachFromFlutterEngine();
        } finally {
            onEngineDetached(pageId, engine, plugin);
        }
    }

    /**
     * 使用 SDK 解绑前的快照通知插件；此时 delegate 可能已被释放。
     */
    private void onEngineDetached(String pageId, FlutterEngine engine, SJPageRoutePlugin plugin) {
        mEngineAttached = false;
        mSharedEngineBinding = null;
        mFlutterNavigator = null;
        mEngine = null;
        if (plugin != null) {
            plugin.onHostDetached(pageId, engine);
        }
    }

    @Override
    public void onStart() {
        super.onStart();
        SJPageRouteLog.d("onStart(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    @Override
    public void onStop() {
        super.onStop();
        SJPageRouteLog.d("onStop(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    @Override
    public void onResume() {
        super.onResume();
        SJPageRouteLog.d("onResume(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        attachSharedEngine();
        updatePageVisibility(true);
    }

    @Override
    public void onPause() {
        updatePageVisibility(false);
        super.onPause();
        SJPageRouteLog.d("onPause(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    private void updatePageVisibility(boolean visible) {
        if (mPageVisible == visible) {
            return;
        }
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        if (!visible) {
            mPageVisible = false;
        }
        if (plugin != null) {
            mPageVisible = visible;
            if (visible) {
                plugin.onAppear(getPageId(), getPageRouteRequest());
            } else {
                plugin.onDisappear(getPageId());
            }
        }
    }

    /**
     * Page pageId
     */
    public synchronized void setPageId(String pageId) {
        mSavedPageState.setPageId(pageId);
    }

    public synchronized String getPageId() {
        return mSavedPageState.pageId();
    }

    /**
     * Page pageRouteRequest
     */
    public synchronized void setPageRouteRequest(SJPageRouteRequest pageRouteRequest) {
        mSavedPageState.setRequest(pageRouteRequest);
    }

    public synchronized SJPageRouteRequest getPageRouteRequest() {
        return mSavedPageState.request();
    }

    public synchronized String getUrlHeadPart() {
        SJPageRouteRequest request = getPageRouteRequest();
        return request == null ? "" : request.getUrlHeadPart();
    }

    /**
     * Page close
     */
    public void close(boolean animated) {
        if (isFinishing()) {
            return;
        }
        finish();
        if (!animated) {
            overridePendingTransition(0, 0);
        }
    }

    /**
     * Page callback
     */
    public void onResult(SJPageRouteRequest pageRouteRequest, String name, Map info) {
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        if (plugin != null) {
            plugin.onResult(pageRouteRequest, name, info);
        }
    }

    /**
     * Flutter Navigator
     */
    @Nullable
    @Override
    public SJFlutterNavigator getFlutterNavigator() {
        return mFlutterNavigator;
    }

    @CallSuper
    @Override
    public void flutterDidPush(String pageId, String pageName, String prevPageId, String prevPageName) {
        SJFlutterNavigator navigator = getFlutterNavigator();
        if (navigator != null) {
            navigator.push(pageId, pageName);
        }
        SJPageRouteLog.d("flutterDidPush(), pageId=" + pageId + ", pageName=" + pageName + ", prevPageId=" + prevPageId + ", prevPageName=" + prevPageName, "", TAG, TAG1, "", "");
    }

    @CallSuper
    @Override
    public void flutterDidPop(String pageId, String pageName, String prevPageId, String prevPageName) {
        SJFlutterNavigator navigator = getFlutterNavigator();
        if (navigator != null) {
            navigator.pop(pageId, pageName);
        }
        SJPageRouteLog.d("flutterDidPop(), pageId=" + pageId + ", pageName=" + pageName + ", prevPageId=" + prevPageId + ", prevPageName=" + prevPageName, "", TAG, TAG1, "", "");
    }

    @CallSuper
    @Override
    public void flutterDidRemove(String pageId, String pageName, String prevPageId, String prevPageName) {
        SJFlutterNavigator navigator = getFlutterNavigator();
        if (navigator != null) {
            navigator.remove(pageId, pageName, prevPageId, prevPageName);
        }
        SJPageRouteLog.d("flutterDidRemove(), pageId=" + pageId + ", pageName=" + pageName + ", prevPageId=" + prevPageId + ", prevPageName=" + prevPageName, "", TAG, TAG1, "", "");
    }

    @CallSuper
    @Override
    public void flutterDidReplace(String newPageId, String newPageName, String oldPageId, String oldPageName) {
        SJFlutterNavigator navigator = getFlutterNavigator();
        if (navigator != null) {
            navigator.replace(newPageId, newPageName, oldPageId, oldPageName);
        }
        SJPageRouteLog.d("flutterDidReplace(), newPageId=" + newPageId + ", newPageName=" + newPageName + ", oldPageId=" + oldPageId + ", oldPageName=" + oldPageName, "", TAG, TAG1, "", "");
    }

    @Override
    public void flutterDidStartUserGesture(String pageId, String pageName, String prevPageId, String prevPageName) {
        SJPageRouteLog.d("flutterDidStartUserGesture(), pageId=" + pageId + ", pageName=" + pageName + ", prevPageId=" + prevPageId + ", prevPageName=" + prevPageName, "", TAG, TAG1, "", "");
    }

    @Override
    public void flutterDidStopUserGesture() {
        SJPageRouteLog.d("flutterDidStopUserGesture()", "", TAG, TAG1, "", "");
    }
}
