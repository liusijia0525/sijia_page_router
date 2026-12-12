package com.sijia.flutter.sijia_page_router.page;

import android.app.Activity;
import android.content.Context;
import android.os.Bundle;
import android.view.View;

import androidx.annotation.CallSuper;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.FragmentActivity;

import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.SJFlutterEngineManager;
import com.sijia.flutter.sijia_page_router.SJPageRoutePlugin;
import com.sijia.flutter.sijia_page_router.SJSharedEngineBinding;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import java.util.Map;

import io.flutter.embedding.android.FlutterFragment;
import io.flutter.embedding.android.FlutterView;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.platform.PlatformPlugin;
import io.flutter.plugin.view.SensitiveContentPlugin;

abstract public class SJFlutterFragment extends FlutterFragment implements SJBaseFlutterPage {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "SJFlutterFragment";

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
    private boolean mHasInitialSavedState;

    /**
     * 是否在顶层
     */
    private boolean mPageVisible;

    /**
     * Flutter
     */
    private FlutterEngine mEngine;
    private boolean mDeferEngineDestruction;
    private SJSharedEngineBinding mSharedEngineBinding;
    // 只为完成已接管的释放通知保留；正常插件查询仍以引擎 registry 为准。
    private SJPageRoutePlugin mPendingReleasePlugin;

    /**
     * Flutter Navigator
     */
    private SJFlutterNavigator mFlutterNavigator;

    /**
     * 共享引擎
     */
    public boolean useSharedEngine() {
        // During SDK onAttach, configureFlutterEngine has not run yet.
        return mEngine == null ? SJFlutterEngineManager.shared().useSharedEngine()
                : SJFlutterEngineManager.shared().isSharedEngine(mEngine);
    }

    public void attachSharedEngine() {
        if (!useSharedEngine() || getView() == null || getActivity() == null) {
            return;
        }
        if (mSharedEngineBinding == null) {
            FlutterView view = getView().findViewById(FLUTTER_VIEW_ID);
            if (view == null) {
                return;
            }
            mSharedEngineBinding = new SJSharedEngineBinding(requireActivity(), getLifecycle(), mEngine, view, this);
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
    public SJPageRoutePlugin getPageRoutePlugin() {
        return mEngine == null ? null : (SJPageRoutePlugin) mEngine.getPlugins().get(SJPageRoutePlugin.class);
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
    public void setInitialSavedState(@Nullable SavedState state) {
        // 先让 AndroidX 校验调用时机；已加入 FragmentManager 时不改本地数据。
        super.setInitialSavedState(state);
        mSavedPageState.restoreInitialState(state, getArguments());
        mHasInitialSavedState = state != null;
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        getPageId();
        mSavedPageState.save(outState);
        super.onSaveInstanceState(outState);
    }

    private void restoreSavedPageState(Bundle savedState) {
        mSavedPageState.restore(savedState, getArguments());
    }

    /**
     * 自建引擎沿用 SDK 默认所有权；提供/缓存引擎可在此显式选择销毁策略。
     */
    protected boolean shouldDestroyPageEngine() {
        return super.shouldDestroyEngineWithHost();
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        restoreSavedPageState(savedInstanceState);
        mPid = android.os.Process.myPid();
        mTid = android.os.Process.myTid();
        mHashCode = System.identityHashCode(this);
        SJPageRouteLog.d("onCreate(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        // Page Manager
        SJPageManager.addPage(this);

        // Super
        super.onCreate(savedInstanceState);

        // Plugin onCreate
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        if (plugin != null) {
            plugin.onCreate(getPageId(), getPageRouteRequest());
        }
    }

    @Override
    public void onDestroy() {
        SJPageRouteLog.d("onDestroy(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");

        updatePageVisibility(false);

        // 只有最终 onDestroy 才开始等待确认，临时 onDestroyView 保留原引擎。
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        boolean changingConfigurations = getActivity() != null && getActivity().isChangingConfigurations();
        boolean retainPage = useSharedEngine() && (changingConfigurations || SJPageManager.getPage(getPageId()) != this);
        if (plugin != null && retainPage && changingConfigurations) {
            plugin.retainSharedPage(getPageId());
        }
        mDeferEngineDestruction = plugin != null && !retainPage &&
                plugin.onDestroy(getPageId(), mEngine, getCachedEngineId(), !useSharedEngine() && shouldDestroyPageEngine());
        mPendingReleasePlugin = mDeferEngineDestruction ? plugin : null;

        try {
            super.onDestroy();
        } finally {
            SJPageManager.removePage(this);
        }
    }

    @Override
    public void onStart() {
        super.onStart();
        SJPageRouteLog.d("onStart(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");
    }

    @Override
    public void onStop() {
        super.onStop();
        SJPageRouteLog.d("onStop(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    @Override
    public void onResume() {
        super.onResume();
        SJPageRouteLog.d("onResume(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");
        updatePageVisibility();
    }

    @Override
    public void onPause() {
        updatePageVisibility(false);
        super.onPause();
        SJPageRouteLog.d("onPause(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");
    }

    private void updatePageVisibility() {
        updatePageVisibility(isResumed() && !isHidden() && getUserVisibleHint());
    }

    private void updatePageVisibility(boolean visible) {
        if (mPageVisible == visible) {
            return;
        }
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        if (!visible) {
            mPageVisible = false;
        }
        if (plugin == null) {
            return;
        }
        mPageVisible = visible;
        if (visible) {
            attachSharedEngine();
            plugin.onAppear(getPageId(), getPageRouteRequest());
        } else {
            plugin.onDisappear(getPageId());
            if (isHidden() || !getUserVisibleHint()) {
                detachSharedEngine();
            }
        }
    }

    @Override
    public void setUserVisibleHint(boolean isVisibleToUser) {
        super.setUserVisibleHint(isVisibleToUser);
        SJPageRouteLog.d("setUserVisibleHint(), isVisibleToUser=" + isVisibleToUser + ", pid=" + mPid + ", tid=" + mTid
                + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");

        // super 已保存 hint；尚无引擎时也不会丢失这次状态变更。
        updatePageVisibility();
    }

    @Override
    public void onHiddenChanged(boolean hidden) {
        super.onHiddenChanged(hidden);
        SJPageRouteLog.d("onHiddenChanged(), hidden=" + hidden + ", pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode
                + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");
        updatePageVisibility();
    }

    @Override
    public void onViewCreated(View view, Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        SJPageRouteLog.d("onViewCreated()", "", TAG, TAG1, "", "");
    }

    @Override
    public void onDestroyView() {
        updatePageVisibility(false);
        detachSharedEngine();
        mSharedEngineBinding = null;
        super.onDestroyView();
        SJPageRouteLog.d("onDestroyView()", "", TAG, TAG1, "", "");
    }

    @Override
    public void onAttach(@NonNull Context context) {
        mDeferEngineDestruction = false;
        mPendingReleasePlugin = null;
        // FlutterFragment 在 super.onAttach 中启动引擎；先恢复身份和请求。
        restoreSavedPageState(null);
        getPageId();
        mSavedPageState.saveArguments(this);
        if (mHasInitialSavedState) {
            // 新工厂的 initialRoute 可能仍是新 UUID；SDK 自建引擎也必须使用恢复后的 ID。
            getArguments().putString(ARG_INITIAL_ROUTE, getPageId());
        }
        SJPageManager.addPage(this);
        super.onAttach(context);
        mEngine = getFlutterEngine();
        SJPageRoutePlugin plugin = getPageRoutePlugin();
        if (plugin != null) {
            mFlutterNavigator = plugin.onHostAttached(getPageId(), mEngine);
        }
        SJPageRouteLog.d("onAttach(), pid=" + android.os.Process.myPid() + ", tid=" + android.os.Process.myTid() + ", this="
                + System.identityHashCode(this), "", TAG, TAG1, "", "");
    }

    @Override
    public void onDetach() {
        updatePageVisibility(false);
        mPageVisible = false;
        String pageId = getPageId();
        FlutterEngine engine = mEngine;
        SJPageRoutePlugin plugin = mPendingReleasePlugin != null ? mPendingReleasePlugin : getPageRoutePlugin();
        try {
            // 必须调用 AndroidX / Flutter 原有 onDetach，完整解绑后再通知插件。
            super.onDetach();
        } finally {
            onEngineDetached(pageId, engine, plugin);
        }
        SJPageRouteLog.d("onDetach(), pid=" + android.os.Process.myPid() + ", tid=" + android.os.Process.myTid() + ", this="
                + System.identityHashCode(this), "", TAG, TAG1, "", "");
    }

    @Override
    public void detachFromFlutterEngine() {
        updatePageVisibility(false);
        String pageId = getPageId();
        FlutterEngine engine = mEngine;
        SJPageRoutePlugin plugin = mPendingReleasePlugin != null ? mPendingReleasePlugin : getPageRoutePlugin();
        try {
            super.detachFromFlutterEngine();
        } finally {
            onEngineDetached(pageId, engine, plugin);
        }
    }

    /**
     * SDK 的 onDetach 会释放 delegate，必须使用解绑前保存的引擎和插件。
     */
    private void onEngineDetached(String pageId, FlutterEngine engine, SJPageRoutePlugin plugin) {
        detachSharedEngine();
        mSharedEngineBinding = null;
        mFlutterNavigator = null;
        mEngine = null;
        mPendingReleasePlugin = null;
        if (plugin != null) {
            plugin.onHostDetached(pageId, engine);
        }
    }

    /**
     * Page pageId
     */
    public synchronized void setPageId(String pageId) {
        restoreSavedPageState(null);
        mSavedPageState.setPageId(pageId);
        mSavedPageState.savePageIdArgument(this);
    }

    public synchronized String getPageId() {
        restoreSavedPageState(null);
        Bundle arguments = getArguments();
        String initialRoute = arguments == null ? null : arguments.getString(ARG_INITIAL_ROUTE);
        return mSavedPageState.pageId("/".equals(initialRoute) ? null : initialRoute);
    }

    /**
     * Page pageRouteRequest
     */
    public synchronized void setPageRouteRequest(SJPageRouteRequest pageRouteRequest) {
        restoreSavedPageState(null);
        mSavedPageState.setRequest(pageRouteRequest);
        mSavedPageState.saveRequestArgument(this);
    }

    public synchronized SJPageRouteRequest getPageRouteRequest() {
        restoreSavedPageState(null);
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
        FragmentActivity activity = getActivity();
        if (activity == null || activity.isFinishing()) {
            return;
        }
        activity.finish();
        if (!animated) {
            activity.overridePendingTransition(0, 0);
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
