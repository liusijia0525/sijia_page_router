package com.sijia.flutter.sijia_page_router.page;

import android.content.Context;
import android.os.Bundle;
import android.view.View;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;
import androidx.fragment.app.FragmentActivity;

import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import java.util.Map;

abstract public class SJNativeFragment extends Fragment implements SJBasePage {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "SJNativeFragment";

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
    public void setInitialSavedState(@Nullable SavedState state) {
        super.setInitialSavedState(state);
        mSavedPageState.restoreInitialState(state, getArguments());
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        getPageId();
        mSavedPageState.save(outState);
        super.onSaveInstanceState(outState);
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        mSavedPageState.restore(savedInstanceState, getArguments());
        mPid = android.os.Process.myPid();
        mTid = android.os.Process.myTid();
        mHashCode = System.identityHashCode(this);
        SJPageRouteLog.d("onCreate(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");

        // Super
        super.onCreate(savedInstanceState);
    }

    @Override
    public void onDestroy() {
        SJPageRouteLog.d("onDestroy(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");

        // Super
        super.onDestroy();

        // Page Manager
        SJPageManager.removePage(this);
    }

    @Override
    public void onStart() {
        super.onStart();
        SJPageRouteLog.d("onStart(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");
    }

    @Override
    public void onResume() {
        super.onResume();
        SJPageRouteLog.d("onResume(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");
    }

    @Override
    public void onPause() {
        super.onPause();
        SJPageRouteLog.d("onPause(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode + ", url=" + getUrlHeadPart(), "", TAG, TAG1, "", "");
    }

    @Override
    public void onStop() {
        super.onStop();
        SJPageRouteLog.d("onStop(), pid=" + mPid + ", tid=" + mTid + ", this=" + mHashCode, "", TAG, TAG1, "", "");
    }

    @Override
    public void onViewCreated(View view, Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        SJPageRouteLog.d("onViewCreated()", "", TAG, TAG1, "", "");
    }

    @Override
    public void onDestroyView() {
        super.onDestroyView();
        SJPageRouteLog.d("onDestroyView()", "", TAG, TAG1, "", "");
    }

    @Override
    public void onAttach(@NonNull Context context) {
        mSavedPageState.restore(null, getArguments());
        mSavedPageState.pageId();
        mSavedPageState.saveArguments(this);
        SJPageManager.addPage(this);
        super.onAttach(context);
        SJPageRouteLog.d("onAttach(), pid=" + android.os.Process.myPid() + ", tid=" + android.os.Process.myTid() + ", this=" + System.identityHashCode(this), "", TAG, TAG1, "", "");
    }

    @Override
    public void onDetach() {
        super.onDetach();
        SJPageRouteLog.d("onDetach(), pid=" + android.os.Process.myPid() + ", tid=" + android.os.Process.myTid() + ", this=" + System.identityHashCode(this), "", TAG, TAG1, "", "");
    }

    /**
     * Page pageId
     */
    public synchronized void setPageId(String pageId) {
        mSavedPageState.restore(null, getArguments());
        mSavedPageState.setPageId(pageId);
        mSavedPageState.savePageIdArgument(this);
    }

    public synchronized String getPageId() {
        mSavedPageState.restore(null, getArguments());
        return mSavedPageState.pageId();
    }

    /**
     * Page pageRouteRequest
     */
    public synchronized void setPageRouteRequest(SJPageRouteRequest pageRouteRequest) {
        mSavedPageState.restore(null, getArguments());
        mSavedPageState.setRequest(pageRouteRequest);
        mSavedPageState.saveRequestArgument(this);
    }

    public synchronized SJPageRouteRequest getPageRouteRequest() {
        if (mSavedPageState.request() == null) {
            mSavedPageState.restore(null, getArguments());
        }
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
        FragmentActivity activity = getActivity();
        if (activity == null || activity.isFinishing()) {
            return;
        }
        activity.finish();
        if (!animated) {
            activity.overridePendingTransition(0, 0);
        }
    }
}
