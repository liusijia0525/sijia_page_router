package com.sijia.flutter.sijia_page_router_example;

import android.os.Bundle;
import android.widget.FrameLayout;

import com.sijia.flutter.sijia_page_router_example.router.page.MyNativeFragmentActivity;

public final class RouterNativeFragmentActivity extends MyNativeFragmentActivity {
    private static final int CONTAINER_ID = 0x00A71F01;

    @Override
    protected void onCreate(Bundle savedState) {
        RouteTestChannel host = RouteTestChannel.shared();
        host.watchFragments(this);
        super.onCreate(savedState);
        host.trackPage(this);
        FrameLayout container = new FrameLayout(this);
        container.setId(CONTAINER_ID);
        setContentView(container);
        if (savedState == null) {
            RouterNativeFragment fragment = new RouterNativeFragment();
            fragment.setPageRouteRequest(getPageRouteRequest());
            getSupportFragmentManager().beginTransaction().add(CONTAINER_ID, fragment, "router_native_fragment").commit();
        }
    }

    RouterNativeFragment pageFragment() {
        return (RouterNativeFragment) getSupportFragmentManager().findFragmentByTag("router_native_fragment");
    }
}
