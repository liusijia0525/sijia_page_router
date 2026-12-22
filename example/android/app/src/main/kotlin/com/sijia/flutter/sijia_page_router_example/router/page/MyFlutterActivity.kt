package com.sijia.flutter.sijia_page_router_example.router.page

import android.content.Context
import android.os.Bundle
import com.sijia.flutter.sijia_page_router.page.SJFlutterActivity
import com.sijia.flutter.sijia_page_router_example.flutter.FlutterEngineManager
import io.flutter.embedding.engine.FlutterEngine

open class MyFlutterActivity : SJFlutterActivity() {
    override fun onPostCreate(savedInstanceState: Bundle?) {
        super.onPostCreate(savedInstanceState)
        PageTypeBadge.install(this, "Flutter")
    }

    override fun createFlutterEngine(context: Context): FlutterEngine =
        FlutterEngineManager.makeEngine(context, pageId)
}
