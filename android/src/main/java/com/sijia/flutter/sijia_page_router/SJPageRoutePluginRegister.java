package com.sijia.flutter.sijia_page_router;

import java.util.HashSet;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

public class SJPageRoutePluginRegister extends HashSet<FlutterPlugin> {
    public SJPageRoutePluginRegister() {
        add(new SJPageRoutePlugin());
    }

    public static void registerWith(FlutterEngine engine) {
        if (!engine.getPlugins().has(SJPageRoutePlugin.class)) {
            engine.getPlugins().add(new SJPageRoutePlugin());
        }
    }
}
