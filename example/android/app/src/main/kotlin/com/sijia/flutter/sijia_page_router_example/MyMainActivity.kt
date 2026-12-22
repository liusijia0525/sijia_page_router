package com.sijia.flutter.sijia_page_router_example

import android.content.Intent
import android.os.Bundle
import com.sijia.flutter.sijia_page_router.SJFlutterEngineManager
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest
import com.sijia.flutter.sijia_page_router_example.router.page.MyFlutterActivity

class MyMainActivity : MyFlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        if (intent.hasExtra("SJ_ROUTER_ENGINE_MODE")) {
            SJFlutterEngineManager.shared().setUseSharedEngine(intent.getStringExtra("SJ_ROUTER_ENGINE_MODE") == "SharedEngine")
        }
        if (savedInstanceState == null) {
            setPageRouteRequest(SJPageRouteRequest("sijia://flutter/main"))
        }
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra("SJ_ROUTER_RUN_AGAIN", false)) {
            RouteTestChannel.shared().runAgain(this)
        }
    }
}
