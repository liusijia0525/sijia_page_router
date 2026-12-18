package com.sijia.flutter.sijia_page_router.page;

import android.os.Bundle;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import java.util.Map;

import io.flutter.embedding.android.FlutterFragmentActivity;

abstract public class SJFlutterFragmentActivity extends FlutterFragmentActivity implements SJBaseFlutterPage {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "BaseFlutterFragAct";

    // FlutterFragmentActivity 使用此 tag 恢复其主 Fragment。
    private static final String FLUTTER_FRAGMENT_TAG = "flutter_fragment";

    /**
     * Log
     */
    private int mPid;
    private int mTid;
    private int mHashCode;

    /**
     * Fragment
     */
    protected SJFlutterFragment mFlutterFragment;

    /**
     * Flutter Navigator
     */
    private SJFlutterNavigator mFlutterNavigator;

    /**
     * Page
     */
    private final SJSavedPageState mSavedPageState = new SJSavedPageState();

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        getPageId();
        mSavedPageState.save(outState);
        super.onSaveInstanceState(outState);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        mPid = android.os.Process.myPid();
        mTid = android.os.Process.myTid();
        mHashCode = System.identityHashCode(this);
        SJPageRouteLog.d("onCreate(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        mSavedPageState.restore(savedInstanceState, null);

        // Page pageRouteRequest
        if (mSavedPageState.request() == null) {
            getIntent().setExtrasClassLoader(SJPageRouteRequest.class.getClassLoader());
            mSavedPageState.setRequest(getIntent().getParcelableExtra(INTENT_PAGE_ROUTE_REQUEST));
        }

        SJPageManager.addPage(this);

        // Super
        super.onCreate(savedInstanceState);
        bindFlutterFragment();
    }

    @Override
    public void onAttachFragment(@NonNull Fragment fragment) {
        super.onAttachFragment(fragment);
        if (fragment instanceof SJFlutterFragment && FLUTTER_FRAGMENT_TAG.equals(fragment.getTag())) {
            mFlutterFragment = (SJFlutterFragment) fragment;
        }
    }

    private void bindFlutterFragment() {
        Fragment fragment = getSupportFragmentManager().findFragmentByTag(FLUTTER_FRAGMENT_TAG);
        if (fragment instanceof SJFlutterFragment) {
            mFlutterFragment = (SJFlutterFragment) fragment;
        }
    }

    @Override
    protected void onDestroy() {
        SJPageRouteLog.d("onDestroy(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        // Super
        super.onDestroy();

        // Page Manager
        SJPageManager.removePage(this);
        mFlutterFragment = null;
    }

    @Override
    public void onStart() {
        super.onStart();
        SJPageRouteLog.d("onStart(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    @Override
    public void onResume() {
        super.onResume();
        SJPageRouteLog.d("onResume(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    @Override
    public void onPause() {
        super.onPause();
        SJPageRouteLog.d("onPause(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    @Override
    public void onStop() {
        super.onStop();
        SJPageRouteLog.d("onStop(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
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
        bindFlutterFragment();
        if (mFlutterFragment == null) {
            return;
        }
        mFlutterFragment.onResult(pageRouteRequest, name, info);
    }

    /**
     * Flutter Navigator
     */
    @Nullable
    @Override
    public SJFlutterNavigator getFlutterNavigator() {
        return mFlutterFragment == null ? null : mFlutterFragment.getFlutterNavigator();
    }

    @Override
    public void flutterDidPush(String pageId, String pageName, String prevPageId, String prevPageName) {
        SJPageRouteLog.d("flutterDidPush(), pageId=" + pageId + ", pageName=" + pageName + ", prevPageId=" + prevPageId + ", prevPageName=" + prevPageName, "", TAG, TAG1, "", "");
    }

    @Override
    public void flutterDidPop(String pageId, String pageName, String prevPageId, String prevPageName) {
        SJPageRouteLog.d("flutterDidPop(), pageId=" + pageId + ", pageName=" + pageName + ", prevPageId=" + prevPageId + ", prevPageName=" + prevPageName, "", TAG, TAG1, "", "");
    }

    @Override
    public void flutterDidRemove(String pageId, String pageName, String prevPageId, String prevPageName) {
        SJPageRouteLog.d("flutterDidRemove(), pageId=" + pageId + ", pageName=" + pageName + ", prevPageId=" + prevPageId + ", prevPageName=" + prevPageName, "", TAG, TAG1, "", "");
    }

    @Override
    public void flutterDidReplace(String newPageId, String newPageName, String oldPageId, String oldPageName) {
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
