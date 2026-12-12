package com.sijia.flutter.sijia_page_router_example;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogUtils;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import androidx.fragment.app.Fragment;
import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.page.SJBasePage;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router_example.router.PageRouter;
import org.json.JSONObject;

import java.lang.ref.WeakReference;
import java.util.Map;

final class RouteTestNativePageActions {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "SJRouteHost";

    private final Handler main = new Handler(Looper.getMainLooper());
    private boolean autoReturnScheduled;
    private boolean openedMixedRoute;
    private int resultsSent;

    View nativeControls(Activity activity, SJBasePage page) {
        LinearLayout layout = new LinearLayout(activity);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(32, 48, 32, 32);
        TextView title = new TextView(activity);
        title.setText("Android native test page\n" + page.getClass().getSimpleName() + "\n" + page.getPageId()
                + "\n\n" + new JSONObject(page.getPageRouteRequest().toMap()).toString());
        layout.addView(title);
        Button pushFlutter = new Button(activity);
        pushFlutter.setText("手动 Push Flutter");
        pushFlutter.setOnClickListener(view -> pushPage(page, "sijia://flutter/test"));
        layout.addView(pushFlutter);
        Button pushNative = new Button(activity);
        pushNative.setText("手动 Push Native");
        pushNative.setOnClickListener(view -> pushPage(page, "sijia://native/test"));
        layout.addView(pushNative);
        TextView results = new TextView(activity);
        results.setText("Results sent: " + resultsSent);
        layout.addView(results);
        Button send = new Button(activity);
        send.setText("Send native-result (repeatable)");
        send.setOnClickListener(view -> {
            sendNativeResult(page);
            results.setText("Results sent: " + resultsSent);
        });
        layout.addView(send);
        Button close = new Button(activity);
        close.setText("Close native page");
        close.setOnClickListener(view -> page.close(true));
        layout.addView(close);
        ScrollView scroll = new ScrollView(activity);
        scroll.addView(layout);
        return scroll;
    }

    private void pushPage(SJBasePage source, String url) {
        SJPageRouteRequest request = new SJPageRouteRequest(url);
        request.fromPageId = source.getPageId();
        PageRouter.shared().open(request);
    }

    void openNextMixedRoute(Activity activity, SJBasePage page) {
        Map<?, ?> body = page.getPageRouteRequest().getBody();
        if (openedMixedRoute || body == null || !(body.get("mixedRouteNext") instanceof Map<?, ?> arguments)) return;
        SJPageRouteRequest request = new SJPageRouteRequest(arguments);
        if (!request.isFlutter()) return;
        openedMixedRoute = true;
        request.fromPageId = page.getPageId();
        main.post(() -> {
            // ActivityLifecycleCallbacks 更新 currentActivity 晚于 Activity.onResume。
            if (PageRouter.shared().currentActivity() == activity) {
                PageRouter.shared().open(request);
            }
        });
    }

    void scheduleNativeReturn(SJBasePage page) {
        SJPageRouteRequest request = page.getPageRouteRequest();
        Object millis = request.getBody() == null ? null : request.getBody().get("autoReturnMillis");
        if (!(millis instanceof Number) || autoReturnScheduled) return;
        autoReturnScheduled = true;
        WeakReference<SJBasePage> weak = new WeakReference<>(page);
        long delay = Math.max(0, Math.min(30000, ((Number) millis).longValue()));
        main.postDelayed(() -> {
            SJBasePage current = weak.get();
            if (current == null) return;
            Activity activity = current instanceof Activity ? (Activity) current : ((Fragment) current).getActivity();
            if (activity == null || activity.isFinishing()) return;
            int count = Math.max(0, Math.min(100, current.getPageRouteRequest().getInt("callbackCount", 1)));
            for (int i = 0; i < count; i++) sendNativeResult(current);
            current.close(true);
        }, delay);
    }

    private void sendNativeResult(SJBasePage page) {
        SJPageRouteRequest request = page.getPageRouteRequest();
        Object token = request.getBody() == null ? null : request.getBody().get("token");
        Map<String, Object> info = RouteTestChannel.map("token", token, "value", 42, "index", resultsSent++);
        SJBasePage source = SJPageManager.getPage(request.fromPageId);
        if (source == null) source = SJPageManager.getHostPage(request.fromPageId);
        RouteTestChannel.shared().event("android.native-result", RouteTestChannel.map("pageId", page.getPageId(), "fromPageId", request.fromPageId,
                "fromFuncId", request.fromFuncId, "info", info, "sourceFound", source != null));
        if (source == null) {
            SJLogUtils.e("Native result source page missing: " + request.fromPageId, "", TAG, TAG1, "", "");
            return;
        }
        source.onResult(request, "native-result", info);
    }
}
