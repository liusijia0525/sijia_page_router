package com.sijia.flutter.sijia_page_router_example;

import android.content.Context;

import androidx.annotation.NonNull;

import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router_example.flutter.FlutterEngineManager;
import com.sijia.flutter.sijia_page_router_example.router.page.MyFlutterFragment;

import java.util.UUID;

import io.flutter.embedding.android.FlutterFragment;
import io.flutter.embedding.android.RenderMode;
import io.flutter.embedding.android.TransparencyMode;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugins.GeneratedPluginRegistrant;

public final class RouterFlutterFragment extends MyFlutterFragment {
    public static RouterFlutterFragment create(SJPageRouteRequest request, TransparencyMode transparencyMode) {
        String id = UUID.randomUUID().toString();
        RouterFlutterFragment fragment = new FlutterFragment.NewEngineFragmentBuilder(RouterFlutterFragment.class)
                .initialRoute(id).renderMode(RenderMode.texture).transparencyMode(transparencyMode).build();
        fragment.setPageId(id);
        fragment.setPageRouteRequest(request);
        return fragment;
    }

    @Override
    public FlutterEngine provideFlutterEngine(@NonNull Context context) {
        // SJFlutterFragment restores the page ID before the SDK calls this method.
        FlutterEngine engine = FlutterEngineManager.makeEngine(context, getPageId());
        GeneratedPluginRegistrant.registerWith(engine);
        return engine;
    }

    @Override
    protected boolean shouldDestroyPageEngine() {
        // This example owns its provided engine. The base preserves it until destroy ACK.
        return true;
    }

    @Override
    public void onHiddenChanged(boolean hidden) {
        super.onHiddenChanged(hidden);
        RouteTestChannel.shared().nativeEvent(this, "fragment.hidden", RouteTestChannel.map("hidden", hidden));
    }

    @Override
    public void setUserVisibleHint(boolean visible) {
        super.setUserVisibleHint(visible);
        RouteTestChannel.shared().nativeEvent(this, "fragment.hint", RouteTestChannel.map("visible", visible));
    }
}
