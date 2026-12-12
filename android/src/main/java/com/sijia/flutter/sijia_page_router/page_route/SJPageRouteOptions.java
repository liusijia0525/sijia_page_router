package com.sijia.flutter.sijia_page_router.page_route;

import com.sijia.flutter.sijia_base_kit.utils.SJMapParser;

import java.util.HashMap;
import java.util.Map;

/**
 * Open 配置
 */
public class SJPageRouteOptions {
    // 页面打开方式，默认：Push
    public OpenStyle openStyle = OpenStyle.Push;
    // 页面背景透明，默认：NO，不透明
    public Boolean pageBgClear = false;
    // 页面背景颜色，默认：null
    public String pageBgColor = "";
    // 黑色状态栏，默认：true
    public Boolean darkStatusBar = true;
    // 隐藏状态栏，默认：false
    public Boolean hideStatusBar = false;
    // 隐藏底部TabBar，默认：YES
    public Boolean hideBottomBar = true;
    // 页面打开是否有跳转动画，默认：YES
    public Boolean hasOpenAnimation = true;

    public SJPageRouteOptions() {

    }

    public SJPageRouteOptions(Map<?, ?> map) {
        if (map != null) {
            // 页面打开方式，默认：Push
            parseOpenStyle(SJMapParser.getString(map, "openStyle", ""));
            // 页面背景透明，默认：NO，不透明
            pageBgClear = SJMapParser.getBoolean(map, "pageBgClear", false);
            // 页面背景颜色，默认：null
            pageBgColor = SJMapParser.getString(map, "pageBgColor", "");
            // 黑色状态栏，默认：true
            darkStatusBar = SJMapParser.getBoolean(map, "darkStatusBar", true);
            // 隐藏状态栏，默认：false
            hideStatusBar = SJMapParser.getBoolean(map, "hideStatusBar", false);
            // 隐藏底部TabBar，默认：YES
            hideBottomBar = SJMapParser.getBoolean(map, "hideBottomBar", true);
            // 页面打开是否有跳转动画，默认：YES
            hasOpenAnimation = SJMapParser.getBoolean(map, "hasOpenAnimation", true);
        }
    }

    private void parseOpenStyle(String openStyle) {
        // 页面打开方式，默认：Push
        if (openStyle != null) {
            switch (openStyle) {
                case "Push":
                    this.openStyle = OpenStyle.Push;
                    break;
                case "Present":
                    this.openStyle = OpenStyle.Present;
                    break;
                case "PresentFullScreen":
                    this.openStyle = OpenStyle.PresentFullScreen;
                    break;
                case "Dialog":
                    this.openStyle = OpenStyle.Dialog;
                    break;
                default:
                    break;
            }
        }
    }

    public Map<String, Object> toMap() {
        Map<String, Object> map = new HashMap<>();
        map.put("openStyle", openStyle.value);
        map.put("pageBgClear", pageBgClear);
        if (pageBgColor != null) {
            map.put("pageBgColor", pageBgColor);
        }
        map.put("darkStatusBar", darkStatusBar);
        map.put("hideStatusBar", hideStatusBar);
        map.put("hideBottomBar", hideBottomBar);
        map.put("hasOpenAnimation", hasOpenAnimation);
        return map;
    }

    /**
     * 样式
     */
    public enum OpenStyle {
        Push("Push"),
        Present("Present"),
        PresentFullScreen("PresentFullScreen"),
        Dialog("Dialog");

        public final String value;

        OpenStyle(String value) {
            this.value = value;
        }
    }
}

