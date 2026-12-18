package com.sijia.flutter.sijia_page_router.page;

import androidx.annotation.UiThread;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Objects;

/**
 * 记录 Flutter 引擎内的 Navigator 路由栈
 */
@UiThread
public final class SJFlutterNavigator {
    /**
     * Flutter Navigator 路由信息
     */
    private static final class SJFlutterRoute {
        final String id;
        final String name;

        SJFlutterRoute(String id, String name) {
            this.id = id;
            this.name = name;
        }
    }

    /**
     * Flutter Navigator 路由栈
     */
    private final List<SJFlutterRoute> flutterRoutes = new ArrayList<>();

    public void push(String pageId, String pageName) {
        flutterRoutes.add(new SJFlutterRoute(pageId, pageName));
    }

    public void pop(String pageId, String pageName) {
        int top = flutterRoutes.size() - 1;
        if (top >= 0 && matches(flutterRoutes.get(top), pageId, pageName)) {
            flutterRoutes.remove(top);
        }
    }

    public void remove(String pageId, String pageName) {
        remove(pageId, pageName, null, null);
    }

    public void remove(String pageId, String pageName, String prevPageId, String prevPageName) {
        int matched = -1;
        // 重名且 ID 相同时，优先匹配前序路由，找不到时沿用最近一项。
        for (int index = flutterRoutes.size() - 1; index >= 0; index--) {
            if (!matches(flutterRoutes.get(index), pageId, pageName)) {
                continue;
            }
            if (matched < 0) {
                matched = index;
            }
            if (prevPageId == null && prevPageName == null) {
                break;
            }
            boolean previousMatches = index == 0 ? "".equals(prevPageId) && "".equals(prevPageName) : matches(flutterRoutes.get(index - 1), prevPageId, prevPageName);
            if (previousMatches) {
                matched = index;
                break;
            }
        }
        if (matched >= 0) {
            flutterRoutes.remove(matched);
        }
    }

    public void replace(String newPageId, String newPageName, String oldPageId, String oldPageName) {
        int index = findFlutterRoute(oldPageId, oldPageName);
        if (index >= 0) {
            flutterRoutes.set(index, new SJFlutterRoute(newPageId, newPageName));
        }
    }

    /**
     * Flutter Navigator 路由名称快照，按栈底到栈顶排序。
     */
    public List<String> getFlutterRouteList() {
        List<String> names = new ArrayList<>(flutterRoutes.size());
        for (SJFlutterRoute route : flutterRoutes) {
            names.add(route.name);
        }
        return Collections.unmodifiableList(names);
    }

    /**
     * 是否包含指定的页面
     */
    public boolean containsFlutterPage(String pageId) {
        if (pageId == null || pageId.isEmpty()) {
            return false;
        }
        for (SJFlutterRoute route : flutterRoutes) {
            if (pageId.equals(route.id)) {
                return true;
            }
        }
        return false;
    }

    /**
     * 按 pageId 和 pageName 查找。
     */
    private int findFlutterRoute(String pageId, String pageName) {
        for (int index = flutterRoutes.size() - 1; index >= 0; index--) {
            if (matches(flutterRoutes.get(index), pageId, pageName)) {
                return index;
            }
        }
        return -1;
    }

    /**
     * 匹配判断
     */
    private boolean matches(SJFlutterRoute route, String pageId, String pageName) {
        return Objects.equals(route.id, pageId) && Objects.equals(route.name, pageName);
    }
}
