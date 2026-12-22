package com.sijia.flutter.sijia_page_router_example;

import android.os.Bundle;

import com.sijia.flutter.sijia_page_router_example.router.page.MyNativeActivity;

public final class RouterNativeActivity extends MyNativeActivity {
    private final RouteTestNativePageActions testActions = new RouteTestNativePageActions();

    @Override
    protected void onCreate(Bundle savedState) {
        super.onCreate(savedState);
        RouteTestChannel host = RouteTestChannel.shared();
        host.trackPage(this);
        setContentView(testActions.nativeControls(this, this));
    }

    @Override
    public void onResume() {
        super.onResume();
        testActions.openNextMixedRoute(this, this);
        testActions.scheduleNativeReturn(this);
    }
}
