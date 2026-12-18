package com.sijia.flutter.sijia_page_router;

import androidx.annotation.NonNull;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;
import com.sijia.flutter.sijia_base_kit.utils.SJMethodParser;
import com.sijia.flutter.sijia_page_router.page.SJFlutterNavigator;
import com.sijia.flutter.sijia_page_router.page.SJBasePage;
import com.sijia.flutter.sijia_page_router.page.SJBaseFlutterPage;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class SJPageRoutePlugin extends SJFlutterPlugin {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "PageRoutePlugin";

    // 卸载后仅区分迟到的销毁确认；其他业务调用继续返回未实现。
    private static final MethodChannel.MethodCallHandler DETACHED_METHOD_HANDLER = (call, result) -> {
        if ("acknowledgeDestroy".equals(call.method)) {
            result.error("sijia_page_router_plugin_detached", "PageRoutePlugin has been detached from its Flutter engine.", null);
        } else {
            result.notImplemented();
        }
    };

    //
    private final SJEngineReleaseAck engineReleaseAck = new SJEngineReleaseAck(this);

    //
    private final Map<String, SJFlutterNavigator> flutterNavigators = new HashMap<>();
    private final Set<String> sharedCreatedPages = new HashSet<>();
    private final Set<String> retainedSharedPages = new HashSet<>();

    public SJPageRoutePlugin() {
        super("SijiaPageMethodChannel", "SijiaPageEventChannel");
    }

    // MethodChannel

    @NonNull
    @Override
    protected MethodChannel.MethodCallHandler getDetachedMethodCallHandler() {
        return DETACHED_METHOD_HANDLER;
    }

    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "getPageInfo":
                getPageInfo(call, result);
                break;
            case "getHostPageInfo":
                getHostPageInfo(call, result);
                break;
            case "sendPageRouteRespond":
                sendPageRouteRespond(call, result);
                break;
            case "open":
                open(call, result);
                break;
            case "close":
                closeForPageId(call, result);
                break;
            case "closeForPageURL":
                closeForPageURL(call, result);
                break;
            case "closeForPageList":
                closeForPageList(call, result);
                break;
            case "backToPageURL":
                backToPageURL(call, result);
                break;
            case "findForPageURL":
                findForPageURL(call, result);
                break;
            case "acknowledgeDestroy":
                acknowledgeDestroy(call, result);
                break;
            case "FlutterNavigator-didPush":
            case "FlutterNavigator-didPop":
            case "FlutterNavigator-didRemove":
            case "FlutterNavigator-didReplace":
            case "FlutterNavigator-didStartUserGesture":
            case "FlutterNavigator-didStopUserGesture":
                flutterRouteEvent(call, result);
                break;
            default:
                result.notImplemented();
        }
    }

    /**
     * 获取页面信息
     */
    private void getPageInfo(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?>)) {
            result.success(Collections.emptyMap());
            return;
        }

        String pageId = SJMethodParser.getString(call, "pageId", "");
        returnPageInfo(SJPageManager.getPage(pageId), result);
    }

    private void getHostPageInfo(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?>)) {
            result.success(Collections.emptyMap());
            return;
        }

        String pageId = SJMethodParser.getString(call, "pageId", "");
        returnPageInfo(SJPageManager.getHostPage(pageId), result);
    }

    private void returnPageInfo(SJBasePage page, MethodChannel.Result result) {
        SJPageRouteRequest request = page == null ? null : page.getPageRouteRequest();
        if (request == null) {
            result.success(Collections.emptyMap());
            return;
        }

        Map<String, Object> info = new HashMap<>();
        info.put("pageId", page.getPageId());
        info.put("pageRouteRequest", request.toMap());
        result.success(info);
    }

    /**
     * 返回数据
     */
    private void sendPageRouteRespond(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?>)) {
            result.success(false);
            return;
        }

        String name = SJMethodParser.getString(call, "name", "");
        Map<?, ?> info = SJMethodParser.getMap(call, "info");
        Map<?, ?> request = SJMethodParser.getMap(call, "pageRouteRequest");
        if (name.isEmpty() || request == null) {
            result.success(false);
            return;
        }

        SJPageRouteRequest pageRouteRequest = new SJPageRouteRequest(request);
        String fromPageId = pageRouteRequest.fromPageId;

        SJBasePage page = SJPageManager.getHostPage(fromPageId);
        if (page != null) {
            page.onResult(pageRouteRequest, name, info == null ? Collections.emptyMap() : info);
        }

        result.success(page != null);
    }

    // 页面路由

    /**
     * 打开页面
     */
    private void open(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?> arguments)) {
            result.success(false);
            return;
        }
        SJPageRouteLog.i("open()", arguments, TAG, TAG1, "", "");

        SJPageRouteRequest pageRouteRequest = new SJPageRouteRequest(call);
        SJPageRouteBridge.PageRouteBridgeDelegate bridge = SJPageRouteBridge.delegate;
        if (bridge != null) {
            bridge.open(pageRouteRequest);
        }
        result.success(true);
    }

    /**
     * 关闭当前页面
     */
    private void closeForPageId(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?> arguments)) {
            result.success(false);
            return;
        }
        SJPageRouteLog.i("closeForPageId()", arguments, TAG, TAG1, "", "");

        String pageId = SJMethodParser.getString(call, "pageId", "");
        boolean animated = SJMethodParser.getBoolean(call, "animated", true);

        SJBasePage page = SJPageManager.getPage(pageId);
        if (page != null) {
            page.close(animated);
        }

        result.success(true);
    }

    /**
     * 关闭指定页面
     */
    private void closeForPageURL(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?> arguments)) {
            result.success(false);
            return;
        }
        SJPageRouteLog.i("closeForPageURL()", arguments, TAG, TAG1, "", "");

        String pageURL = SJMethodParser.getString(call, "pageURL", "");
        boolean animated = SJMethodParser.getBoolean(call, "animated", true);

        SJPageRouteBridge.PageRouteBridgeDelegate bridge = SJPageRouteBridge.delegate;
        if (bridge != null) {
            bridge.closeForPageURL(pageURL, animated);
        }

        result.success(true);
    }

    /**
     * 关闭多个页面
     */
    private void closeForPageList(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?> arguments)) {
            result.success(false);
            return;
        }
        SJPageRouteLog.i("closeForPageList()", arguments, TAG, TAG1, "", "");

        List<?> entries = SJMethodParser.getList(call, "pageList");
        if (entries == null || entries.stream().anyMatch(entry -> !(entry instanceof String))) {
            result.error("sijia_page_router_invalid_arguments", "pageList must be an array of strings.", null);
            return;
        }
        @SuppressWarnings("unchecked")
        List<String> pageList = (List<String>) entries;
        boolean animated = SJMethodParser.getBoolean(call, "animated", true);

        SJPageRouteBridge.PageRouteBridgeDelegate bridge = SJPageRouteBridge.delegate;
        if (bridge != null && !pageList.isEmpty()) {
            bridge.closeForPageList(pageList, animated);
        }

        result.success(true);
    }

    /**
     * 返回到某个页面
     */
    private void backToPageURL(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?> arguments)) {
            result.success(false);
            return;
        }
        SJPageRouteLog.i("backToPageURL()", arguments, TAG, TAG1, "", "");

        String pageURL = SJMethodParser.getString(call, "pageURL", "");
        boolean animated = SJMethodParser.getBoolean(call, "animated", true);

        SJPageRouteBridge.PageRouteBridgeDelegate bridge = SJPageRouteBridge.delegate;
        if (bridge != null) {
            bridge.backToPageURL(pageURL, animated);
        }

        result.success(true);
    }

    // 页面查询

    /**
     * 查找页面，返回PageId，为空(空串)则不存在
     */
    private void findForPageURL(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?> arguments)) {
            result.success("");
            return;
        }
        SJPageRouteLog.i("findForPageURL()", arguments, TAG, TAG1, "", "");

        String pageURL = SJMethodParser.getString(call, "pageURL", "");
        SJPageRouteBridge.PageRouteBridgeDelegate bridge = SJPageRouteBridge.delegate;
        String pageId = bridge == null ? null : bridge.findForPageURL(pageURL);
        result.success(pageId == null ? "" : pageId);
    }

    /**
     * 页面生命周期：回调
     */
    public void onResult(SJPageRouteRequest pageRouteRequest, String name, Map<?, ?> info) {
        if (pageRouteRequest == null || name == null || name.isEmpty()) {
            return;
        }
        Map<String, Object> event = new HashMap<>();
        event.put("pageRouteRequest", pageRouteRequest.toMap());
        event.put("name", name);
        event.put("info", info != null ? info : Collections.emptyMap());
        sendEventToFlutter("onResult", event);
    }

    // 页面生命周期

    /**
     * 页面生命周期：创建
     */
    public void onCreate(String pageId, SJPageRouteRequest pageRouteRequest) {
        if (pageId == null) {
            return;
        }
        if (SJFlutterEngineManager.shared().isSharedEngine(SJPageManager.engine(pageId)) && !sharedCreatedPages.add(pageId)) {
            return;
        }

        Map<String, Object> event = new HashMap<>();
        event.put("pageId", pageId);
        event.put("pageRouteRequest", pageRouteRequest == null ? Collections.emptyMap() : pageRouteRequest.toMap());
        sendEventToFlutter("onCreate", event);
    }

    /**
     * 为 Dart 保活引擎；SDK 仍正常解绑，最终销毁交给 ACK 或五秒兜底。
     */
    @UiThread
    public boolean onDestroy(String pageId, FlutterEngine engine, String engineCacheId, boolean destroyOnAck) {
        sharedCreatedPages.remove(pageId);
        retainedSharedPages.remove(pageId);
        return engineReleaseAck.onDestroy(pageId, engine, engineCacheId, destroyOnAck, () -> {
            Map<String, Object> event = new HashMap<>();
            event.put("pageId", pageId);
            syncEventToFlutter("onDestroy", event);
        });
    }

    /**
     * 页面生命周期：显示
     */
    public void onAppear(String pageId, SJPageRouteRequest pageRouteRequest) {
        if (pageId == null) {
            return;
        }

        Map<String, Object> event = new HashMap<>();
        event.put("pageId", pageId);
        event.put("pageRouteRequest", pageRouteRequest == null ? Collections.emptyMap() : pageRouteRequest.toMap());
        sendEventToFlutter("onAppear", event);
    }

    /**
     * 页面生命周期：隐藏
     */
    public void onDisappear(String pageId) {
        if (pageId == null) {
            return;
        }

        Map<String, Object> event = new HashMap<>();
        event.put("pageId", pageId);
        sendEventToFlutter("onDisappear", event);
    }

    // 宿主绑定与引擎释放

    /**
     * 登记当前页面的独立引擎；同 ID 重建时旧引擎仍可等待自己的销毁确认。
     */
    @UiThread
    @NonNull
    public SJFlutterNavigator onHostAttached(String pageId, FlutterEngine engine) {
        engineReleaseAck.onHostAttached(pageId, engine);
        retainedSharedPages.remove(pageId);
        // Each native host owns its routes, including hosts sharing the same plugin.
        return flutterNavigators.computeIfAbsent(pageId, ignored -> new SJFlutterNavigator());
    }

    /**
     * 必须由宿主在 SDK super.onDestroy / onDetach 完成后调用。
     */
    @UiThread
    public void onHostDetached(String pageId, FlutterEngine engine) {
        if (SJFlutterEngineManager.shared().isSharedEngine(engine)
                && (retainedSharedPages.contains(pageId) || SJPageManager.getPage(pageId) != null)) {
            return;
        }
        engineReleaseAck.onHostDetached(pageId, engine);
        if (SJPageManager.getPage(pageId) == null) {
            flutterNavigators.remove(pageId);
        }
    }

    /**
     * Configuration changes replace the native host while retaining the shared Dart page.
     */
    @UiThread
    public void retainSharedPage(String pageId) {
        retainedSharedPages.add(pageId);
    }

    private void acknowledgeDestroy(MethodCall call, MethodChannel.Result result) {
        String pageId = SJMethodParser.getString(call, "pageId", null);
        engineReleaseAck.acknowledge(pageId, result::success);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        engineReleaseAck.onPluginDetached();
        flutterNavigators.clear();
        sharedCreatedPages.clear();
        retainedSharedPages.clear();
        super.onDetachedFromEngine(binding);
    }

    // Flutter Navigator

    private void flutterRouteEvent(MethodCall call, MethodChannel.Result result) {
        if (!(call.arguments instanceof Map<?, ?> arguments)) {
            result.success(false);
            return;
        }
        SJPageRouteLog.d("flutterRouteEvent(), event=" + call.method, arguments, TAG, TAG1, "", "");

        // Flutter 容器
        String hostPageId = SJMethodParser.getString(call, "hostPageId", "");
        // Push/Pop
        String pageId = SJMethodParser.getString(call, "pageId", "");
        String pageName = SJMethodParser.getString(call, "pageName", "");
        String prevPageId = SJMethodParser.getString(call, "prevPageId", "");
        String prevPageName = SJMethodParser.getString(call, "prevPageName", "");
        // Replace
        String newPageId = SJMethodParser.getString(call, "newPageId", "");
        String newPageName = SJMethodParser.getString(call, "newPageName", "");
        String oldPageId = SJMethodParser.getString(call, "oldPageId", "");
        String oldPageName = SJMethodParser.getString(call, "oldPageName", "");

        // page
        SJBasePage host = SJPageManager.getPage(hostPageId);
        if (!(host instanceof SJBaseFlutterPage page)) {
            result.success(false);
            return;
        }
        // 独立引擎重建后，旧引擎发出的事件不能交给同 ID 的新宿主。
        FlutterEngine engine = SJPageManager.engine(page.getPageId());
        if (engine == null || engine.getPlugins().get(SJPageRoutePlugin.class) != this) {
            result.success(false);
            return;
        }

        switch (call.method) {
            case "FlutterNavigator-didPush":
                page.flutterDidPush(pageId, pageName, prevPageId, prevPageName);
                break;
            case "FlutterNavigator-didPop":
                page.flutterDidPop(pageId, pageName, prevPageId, prevPageName);
                break;
            case "FlutterNavigator-didRemove":
                page.flutterDidRemove(pageId, pageName, prevPageId, prevPageName);
                break;
            case "FlutterNavigator-didReplace":
                page.flutterDidReplace(newPageId, newPageName, oldPageId, oldPageName);
                break;
            case "FlutterNavigator-didStartUserGesture":
                page.flutterDidStartUserGesture(pageId, pageName, prevPageId, prevPageName);
                break;
            case "FlutterNavigator-didStopUserGesture":
                page.flutterDidStopUserGesture();
                break;
            default:
                result.success(false);
                return;
        }
        result.success(true);
    }
}
