package com.sijia.flutter.sijia_page_router.utils;

import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogUtils;
import com.sijia.flutter.sijia_page_router.SJPageManager;

import java.util.Map;

public class SJPageRouteLog {

    /**
     * Debug
     */
    public static void d(String msg, String extra, String tag, String tag1, String tag2, String tag3) {
        if (SJPageManager.printDebugLog) {
            SJLogUtils.d(msg, extra, tag, tag1, tag2, tag3);
        }
    }

    public static void d(String msg, Map map, String tag, String tag1, String tag2, String tag3) {
        if (SJPageManager.printDebugLog) {
            SJLogUtils.d(msg, map, tag, tag1, tag2, tag3);
        }
    }

    /**
     * Info
     */
    public static void i(String msg, String extra, String tag, String tag1, String tag2, String tag3) {
        SJLogUtils.i(msg, extra, tag, tag1, tag2, tag3);
    }

    public static void i(String msg, Map map, String tag, String tag1, String tag2, String tag3) {
        SJLogUtils.i(msg, map, tag, tag1, tag2, tag3);
    }

    /**
     * Error
     */
    public static void e(String msg, String extra, String tag, String tag1, String tag2, String tag3) {
        SJLogUtils.e(msg, extra, tag, tag1, tag2, tag3);
    }

    public static void e(String msg, Map map, String tag, String tag1, String tag2, String tag3) {
        SJLogUtils.e(msg, map, tag, tag1, tag2, tag3);
    }

}
