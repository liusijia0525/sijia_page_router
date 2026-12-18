package com.sijia.flutter.sijia_page_router;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;

import java.util.List;

public class SJPageRouteBridge {
    // 桥接代理
    @Nullable
    public static PageRouteBridgeDelegate delegate;

    /**
     * 桥接接口
     */
    public interface PageRouteBridgeDelegate {
        /**
         * 路由跳转
         *
         * @param pageRouteRequest 跳转信息
         */
        void open(@NonNull SJPageRouteRequest pageRouteRequest);

        void closeForPageURL(@NonNull String pageURL, boolean animated);

        void closeForPageList(@NonNull List<String> pageList, boolean animated);

        void backToPageURL(@NonNull String pageURL, boolean animated);

        @Nullable
        String findForPageURL(@NonNull String pageURL);
    }
}
