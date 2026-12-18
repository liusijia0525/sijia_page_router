package com.sijia.flutter.sijia_page_router.page;

import androidx.annotation.Nullable;

/** 接收 Flutter Navigator 事件 */
public interface SJBaseFlutterPage extends SJBasePage {
    /** 页面绑定 Flutter 引擎后提供 Navigator。 */
    @Nullable
    SJFlutterNavigator getFlutterNavigator();

    void flutterDidPush(String pageId, String pageName, String prevPageId, String prevPageName);

    void flutterDidPop(String pageId, String pageName, String prevPageId, String prevPageName);

    void flutterDidRemove(String pageId, String pageName, String prevPageId, String prevPageName);

    void flutterDidReplace(String newPageId, String newPageName, String oldPageId, String oldPageName);

    void flutterDidStartUserGesture(String pageId, String pageName, String prevPageId, String prevPageName);

    void flutterDidStopUserGesture();
}
