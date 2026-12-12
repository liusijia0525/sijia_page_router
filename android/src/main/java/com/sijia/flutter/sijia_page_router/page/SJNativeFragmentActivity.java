package com.sijia.flutter.sijia_page_router.page;

import android.os.Bundle;

import androidx.annotation.NonNull;
import androidx.fragment.app.FragmentActivity;

import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import java.util.Map;


abstract public class SJNativeFragmentActivity extends FragmentActivity implements SJBasePage {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "BaseNativeFragAct";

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
    }

    @Override
    protected void onDestroy() {
        SJPageRouteLog.d("onDestroy(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        // Super
        super.onDestroy();

        // Page Manager
        SJPageManager.removePage(this);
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
     * Page callback
     */
    public void onResult(SJPageRouteRequest pageRouteRequest, String name, Map info) {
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
}
