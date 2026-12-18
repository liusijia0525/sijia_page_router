package com.sijia.flutter.sijia_page_router;

import static org.junit.Assert.*;
import static org.mockito.Mockito.*;

import android.os.Handler;
import android.os.Looper;
import android.view.View;

import com.sijia.flutter.sijia_page_router.page.SJFlutterActivity;
import com.sijia.flutter.sijia_page_router.page.SJFlutterNavigator;
import com.sijia.flutter.sijia_page_router.page.SJBasePage;
import com.sijia.flutter.sijia_page_router.page.SJBaseFlutterPage;
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import org.junit.Test;
import org.mockito.MockedConstruction;
import org.mockito.MockedStatic;

import java.util.List;
import java.util.Map;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class SJPageRoutePluginTest {
    private static final class CapturingPlugin extends SJPageRoutePlugin {
        final java.util.List<Map> events = new java.util.ArrayList<>();
        @Override protected void sendEventToFlutter(String name, Map info) {
            events.add(Map.of("name", name, "info", info));
        }
    }

    @Test public void sharedHostRecreationRetainsDartPageAndNavigatorUntilFinalClose() {
        try (MockedStatic<Looper> looper = mockStatic(Looper.class);
             MockedConstruction<Handler> handlers = mockConstruction(Handler.class);
             MockedStatic<SJFlutterEngineManager> managers = mockStatic(SJFlutterEngineManager.class)) {
            SJFlutterEngineManager manager = mock(SJFlutterEngineManager.class);
            managers.when(SJFlutterEngineManager::shared).thenReturn(manager);
            CapturingPlugin plugin = new CapturingPlugin();
            FlutterEngine engine = mock(FlutterEngine.class, RETURNS_DEEP_STUBS);
            when(manager.isSharedEngine(engine)).thenReturn(true);
            when(engine.getPlugins().get(SJPageRoutePlugin.class)).thenReturn(plugin);
            try {
                SJPageRouteRequest request = new SJPageRouteRequest("sijia://flutter/test");
                SJFlutterNavigator original = plugin.onHostAttached("a", engine);
                original.push("nested", "/nested");
                plugin.onCreate("a", request);
                plugin.retainSharedPage("a");
                plugin.onHostDetached("a", engine);
                assertSame(original, plugin.onHostAttached("a", engine));
                plugin.onCreate("a", request);
                plugin.onAppear("a", request);
                assertTrue(original.containsFlutterPage("nested"));
                assertEquals(2, plugin.events.size());
                assertEquals("onCreate", plugin.events.get(0).get("name"));
                assertEquals(request.toMap(), ((Map) plugin.events.get(0).get("info")).get("pageRouteRequest"));
                plugin.onDestroy("a", engine, null, true);
                assertEquals("onDestroy", plugin.events.get(2).get("name"));
            } finally {
                SJPageManager.removeEngines(plugin);
            }
        }
    }

    @Test public void observerUsesHostPageIdAndKeepsSharedHostsSeparate() {
        try (MockedStatic<Looper> looper = mockStatic(Looper.class);
             MockedConstruction<Handler> handlers = mockConstruction(Handler.class);
             MockedStatic<SJPageRouteLog> log = mockStatic(SJPageRouteLog.class)) {
            SJPageRoutePlugin plugin = new SJPageRoutePlugin();
            FlutterEngine engine = mock(FlutterEngine.class, RETURNS_DEEP_STUBS);
            when(engine.getPlugins().get(SJPageRoutePlugin.class)).thenReturn(plugin);
            SJBaseFlutterPage a = mock(SJBaseFlutterPage.class);
            SJBaseFlutterPage b = mock(SJBaseFlutterPage.class);
            when(a.getPageId()).thenReturn("a");
            when(b.getPageId()).thenReturn("b");
            SJFlutterNavigator aNavigator = plugin.onHostAttached("a", engine);
            SJFlutterNavigator bNavigator = plugin.onHostAttached("b", engine);
            when(a.getFlutterNavigator()).thenReturn(aNavigator);
            when(b.getFlutterNavigator()).thenReturn(bNavigator);
            bNavigator.push("route-b", "/b");
            SJPageManager.addPage(a);
            SJPageManager.addPage(b);
            try {
                MethodChannel.Result result = mock(MethodChannel.Result.class);
                plugin.onMethodCall(new MethodCall("FlutterNavigator-didPush",
                        Map.of("hostPageId", "/", "pageId", "route-a", "pageName", "/a")), result);
                verify(a).flutterDidPush("route-a", "/a", "", "");

                Map<String, String> removal = Map.of("hostPageId", "a", "pageId", "route-b", "pageName", "/b",
                        "prevPageId", "route-a", "prevPageName", "/a");
                plugin.onMethodCall(new MethodCall("FlutterNavigator-didRemove", removal), result);
                verify(a).flutterDidRemove("route-b", "/b", "route-a", "/a");
                verify(b, never()).flutterDidRemove(anyString(), anyString(), anyString(), anyString());
                assertTrue(bNavigator.containsFlutterPage("route-b"));

                plugin.onMethodCall(new MethodCall("FlutterNavigator-didStartUserGesture", removal), result);
                plugin.onMethodCall(new MethodCall("FlutterNavigator-didStopUserGesture", Map.of("hostPageId", "a")), result);
                verify(a).flutterDidStartUserGesture("route-b", "/b", "route-a", "/a");
                verify(a).flutterDidStopUserGesture();
                verify(result, times(4)).success(true);

                SJPageManager.removePage(b);
                plugin.onMethodCall(new MethodCall("FlutterNavigator-didPop",
                        Map.of("hostPageId", "b", "pageId", "route-b", "pageName", "/b")), result);
                assertTrue(bNavigator.containsFlutterPage("route-b"));

                SJPageRoutePlugin oldPlugin = new SJPageRoutePlugin();
                oldPlugin.onMethodCall(new MethodCall("FlutterNavigator-didReplace",
                        Map.of("hostPageId", "a", "oldPageId", "route-a", "oldPageName", "/a",
                                "newPageId", "replacement", "newPageName", "/new")), result);
                verify(a, never()).flutterDidReplace(anyString(), anyString(), anyString(), anyString());
                verify(result, times(2)).success(false);
            } finally {
                SJPageManager.removePage(a);
                SJPageManager.removePage(b);
                SJPageManager.removeEngines(plugin);
            }
        }
    }

    @Test public void hostLookupAcceptsRootAliasNativeIdAndRegisteredFlutterRoute() {
        try (MockedStatic<Looper> looper = mockStatic(Looper.class);
             MockedStatic<View> views = mockStatic(View.class);
             MockedConstruction<Handler> handlers = mockConstruction(Handler.class)) {
            SJPageRoutePlugin plugin = new SJPageRoutePlugin();
            SJFlutterActivity page = mock(SJFlutterActivity.class);
            SJFlutterNavigator navigator = new SJFlutterNavigator();
            navigator.push("nested", "/nested");
            when(page.getPageId()).thenReturn("host");
            when(page.getFlutterNavigator()).thenReturn(navigator);
            SJPageRouteRequest request = new SJPageRouteRequest("sijia://flutter/test");
            when(page.getPageRouteRequest()).thenReturn(request);
            SJPageManager.addPage(page);
            try {
                MethodChannel.Result result = mock(MethodChannel.Result.class);
                for (String pageId : new String[] { "/", "host", "nested" }) {
                    plugin.onMethodCall(new MethodCall("getHostPageInfo", Map.of("pageId", pageId)), result);
                    verify(result).success(Map.of("pageId", "host", "pageRouteRequest", request.toMap()));
                    reset(result);
                }
                navigator.remove("nested", "/nested");
                plugin.onMethodCall(new MethodCall("getHostPageInfo", Map.of("pageId", "nested")), result);
                verify(result).success(Map.of());
            } finally {
                SJPageManager.removePage(page);
            }
        }
    }

    @Test public void invalidCloseListIsRejectedBeforeClosingAnyPage() {
        try (MockedStatic<Looper> looper = mockStatic(Looper.class);
             MockedConstruction<Handler> handlers = mockConstruction(Handler.class);
             MockedStatic<SJPageRouteLog> log = mockStatic(SJPageRouteLog.class)) {
            SJPageRoutePlugin plugin = new SJPageRoutePlugin();
            MethodChannel.Result result = mock(MethodChannel.Result.class);
            plugin.onMethodCall(new MethodCall("closeForPageList", Map.of("pageList", java.util.List.of("sijia://flutter/test", 42))), result);
            plugin.onMethodCall(new MethodCall("closeForPageList", List.of()), result);
            verify(result, times(2)).error("sijia_page_router_invalid_arguments", "pageList must be an array of strings.", null);
        }
    }

    @Test public void urlOperationsUseBridgeAndDefaultToAnimated() {
        try (MockedStatic<Looper> looper = mockStatic(Looper.class);
             MockedConstruction<Handler> handlers = mockConstruction(Handler.class);
             MockedStatic<SJPageRouteLog> log = mockStatic(SJPageRouteLog.class)) {
            SJPageRouteBridge.PageRouteBridgeDelegate original = SJPageRouteBridge.delegate;
            SJPageRouteBridge.PageRouteBridgeDelegate delegate = mock(SJPageRouteBridge.PageRouteBridgeDelegate.class);
            SJPageRouteBridge.delegate = delegate;
            try {
                SJPageRoutePlugin plugin = new SJPageRoutePlugin();
                MethodChannel.Result result = mock(MethodChannel.Result.class);
                String url = "sijia://native/test?token=one";
                Map<String, String> arguments = Map.of("pageURL", url);
                plugin.onMethodCall(new MethodCall("closeForPageURL", arguments), result);
                plugin.onMethodCall(new MethodCall("closeForPageList", Map.of("pageList", List.of(url))), result);
                plugin.onMethodCall(new MethodCall("backToPageURL", arguments), result);
                when(delegate.findForPageURL(url)).thenReturn("host");
                plugin.onMethodCall(new MethodCall("findForPageURL", arguments), result);
                verify(delegate).closeForPageURL(url, true);
                verify(delegate).closeForPageList(List.of(url), true);
                verify(delegate).backToPageURL(url, true);
                verify(result).success("host");
                verify(result, times(3)).success(true);

                SJPageRouteBridge.delegate = null;
                SJBasePage page = mock(SJBasePage.class);
                when(page.getPageId()).thenReturn("registered");
                when(page.getPageRouteRequest()).thenReturn(new SJPageRouteRequest("sijia://native/test"));
                SJPageManager.addPage(page);
                try {
                    plugin.onMethodCall(new MethodCall("closeForPageURL", arguments), result);
                    plugin.onMethodCall(new MethodCall("findForPageURL", arguments), result);
                    verify(page, never()).close(anyBoolean());
                    verify(result).success("");
                } finally {
                    SJPageManager.removePage(page);
                }
            } finally {
                SJPageRouteBridge.delegate = original;
            }
        }
    }

    @Test public void malformedRequestFieldsFallBackToDefaults() {
        MethodCall call = new MethodCall("open", Map.of("url", 17, "body", "invalid",
                "options", Map.of("openStyle", 42), "fromPageId", List.of(1), "fromFuncId", ""));
        SJPageRouteRequest request = new SJPageRouteRequest(call);
        assertEquals("", request.getUrl());
        assertTrue(request.getBody().isEmpty());
        assertEquals("Push", request.getConfig().openStyle.value);
        assertNull(request.fromPageId);
        assertNull(request.fromFuncId);
        assertEquals(request.toMap(), new SJPageRouteRequest((Map<?, ?>) call.arguments).toMap());
    }
}
