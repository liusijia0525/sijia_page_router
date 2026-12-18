package com.sijia.flutter.sijia_page_router.page;

import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;

import java.util.Map;

/**
 * 页面接口
 */
public interface SJBasePage {
    // 入参
    public static final String INTENT_PAGE_ROUTE_REQUEST = "pageRouteRequest";

    /**
     * Page pageId
     */
    String getPageId();

    /**
     * Page pageRouteRequest
     */
    SJPageRouteRequest getPageRouteRequest();

    /**
     * Page callback
     */
    void onResult(SJPageRouteRequest pageRouteRequest, String name, Map<?, ?> info);

    /**
     * Page close
     */
    void close(boolean animated);
}
