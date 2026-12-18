package com.sijia.flutter.sijia_page_router;

import androidx.annotation.Nullable;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_page_router.page.SJFlutterActivity;
import com.sijia.flutter.sijia_page_router.page.SJFlutterFragment;
import com.sijia.flutter.sijia_page_router.page.SJBasePage;
import com.sijia.flutter.sijia_page_router.page.SJBaseFlutterPage;

import java.lang.ref.WeakReference;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.Iterator;
import java.util.List;
import java.util.Map;

import io.flutter.embedding.engine.FlutterEngine;

/**
 * 页面弱引用和页面引擎管理。销毁确认由 SJEngineReleaseAck 管理。
 */
public final class SJPageManager {
    // 页面路由栈
    private static final List<WeakReference<SJBasePage>> list = new ArrayList<>();

    // 当前引擎按页面 ID 查询；等待确认的旧引擎由 SJEngineReleaseAck 保活。
    private static final Map<String, FlutterEngine> engines = new HashMap<>();

    // 是否打印Debug日志
    public static boolean printDebugLog = false;

    // 页面路由判断
    public static String scheme = "sijia";

    private SJPageManager() {
    }

    /**
     * 页面管理，添加实例。
     */
    public static void addPage(SJBasePage page) {
        if (page == null) {
            return;
        }
        synchronized (list) {
            boolean registered = false;
            Iterator<WeakReference<SJBasePage>> iterator = list.iterator();
            while (iterator.hasNext()) {
                SJBasePage current = iterator.next().get();
                if (current == null) {
                    iterator.remove();
                } else if (current == page) {
                    registered = true;
                }
            }
            if (!registered) {
                list.add(new WeakReference<>(page));
            }
        }
    }

    /**
     * 按实例移除，避免同 ID 的新页面被旧页面的销毁回调误删。
     */
    public static void removePage(SJBasePage page) {
        if (page == null) {
            return;
        }
        synchronized (list) {
            Iterator<WeakReference<SJBasePage>> iterator = list.iterator();
            while (iterator.hasNext()) {
                WeakReference<SJBasePage> weak = iterator.next();
                SJBasePage current = weak.get();
                if (current == null || current == page) {
                    weak.clear();
                    iterator.remove();
                }
            }
        }
    }

    /**
     * 返回登记顺序的快照；页面方法及插件回调不在列表锁内执行。
     */
    public static ArrayList<SJBasePage> getAllPages() {
        ArrayList<SJBasePage> pages = new ArrayList<>();
        synchronized (list) {
            Iterator<WeakReference<SJBasePage>> iterator = list.iterator();
            while (iterator.hasNext()) {
                SJBasePage page = iterator.next().get();
                if (page == null) {
                    iterator.remove();
                } else {
                    pages.add(page);
                }
            }
        }
        pages.removeIf(page -> page.getPageId() == null);
        return pages;
    }

    /**
     * 重建期间可能短暂存在同 ID 的两个实例，优先返回后登记的页面。
     */
    @Nullable
    public static SJBasePage getPage(String pageId) {
        if (pageId == null || pageId.isEmpty()) {
            return null;
        }
        ArrayList<SJBasePage> pages = getAllPages();
        if ("/".equals(pageId)) {
            return pages.isEmpty() ? null : pages.get(0);
        }
        for (int i = pages.size() - 1; i >= 0; i--) {
            SJBasePage page = pages.get(i);
            if (pageId.equals(page.getPageId())) {
                return page;
            }
        }
        return null;
    }

    /**
     * Resolve a Flutter route ID to its actual native host, excluding Activity wrappers.
     */
    @Nullable
    public static SJBasePage getHostPage(String pageId) {
        if (pageId == null || pageId.isEmpty()) {
            return null;
        }
        //
        SJBasePage page = getPage(pageId);
        if (page != null) {
            return page;
        }
        //
        ArrayList<SJBasePage> pages = getAllPages();
        for (int i = pages.size() - 1; i >= 0; i--) {
            page = pages.get(i);
            if ((page instanceof SJFlutterActivity || page instanceof SJFlutterFragment)) {
                SJBaseFlutterPage flutterPage = (SJBaseFlutterPage) page;
                if (flutterPage.getFlutterNavigator() != null && flutterPage.getFlutterNavigator().containsFlutterPage(pageId)) {
                    return page;
                }
            }
        }
        return null;
    }

    /**
     * 查找仍绑定目标插件的 Flutter 页面。
     */
    @Nullable
    public static SJBasePage getFlutterHostPageForPlugin(SJPageRoutePlugin plugin) {
        if (plugin == null) {
            return null;
        }
        ArrayList<SJBasePage> pages = getAllPages();
        for (int i = pages.size() - 1; i >= 0; i--) {
            SJBasePage page = pages.get(i);
            if (getPageRoutePlugin(page) == plugin) {
                return page;
            }
        }
        return null;
    }

    // 页面引擎索引：共享模式下多个页面可指向同一引擎。

    @Nullable
    public static FlutterEngine engine(String pageId) {
        if (pageId == null || pageId.isEmpty()) {
            return null;
        }
        synchronized (engines) {
            return engines.get(pageId);
        }
    }

    @UiThread
    static void addEngine(String pageId, FlutterEngine engine) {
        if (pageId == null || pageId.isEmpty() || engine == null) {
            return;
        }
        synchronized (engines) {
            engines.put(pageId, engine);
        }
    }

    /**
     * 只移除仍指向指定引擎的索引，旧页面清理不会误删重建后的新引擎。
     */
    @UiThread
    static void removeEngine(String pageId, FlutterEngine expectedEngine) {
        if (pageId == null || expectedEngine == null) {
            return;
        }
        synchronized (engines) {
            if (engines.get(pageId) == expectedEngine) {
                engines.remove(pageId);
            }
        }
    }

    /**
     * 插件被移除或引擎销毁时，清理该插件所属的当前索引。
     */
    @UiThread
    static void removeEngines(SJPageRoutePlugin plugin) {
        if (plugin == null) {
            return;
        }
        synchronized (engines) {
            engines.entrySet().removeIf(entry -> entry.getValue().getPlugins().get(SJPageRoutePlugin.class) == plugin);
        }
    }

    @Nullable
    private static SJPageRoutePlugin getPageRoutePlugin(SJBasePage page) {
        if (page instanceof SJFlutterActivity) {
            return ((SJFlutterActivity) page).getPageRoutePlugin();
        }
        if (page instanceof SJFlutterFragment) {
            return ((SJFlutterFragment) page).getPageRoutePlugin();
        }
        return null;
    }

}
