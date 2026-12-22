package com.sijia.flutter.sijia_page_router_example.router

import android.app.Activity
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest
import com.sijia.flutter.sijia_page_router_example.RouterFragmentActivity
import com.sijia.flutter.sijia_page_router_example.RouterNativeActivity
import com.sijia.flutter.sijia_page_router_example.RouterNativeFragmentActivity
import com.sijia.flutter.sijia_page_router_example.router.page.MyFlutterActivity
import com.sijia.flutter.sijia_page_router_example.router.page.MyFlutterFragmentActivity
import com.sijia.flutter.sijia_page_router_example.router.page.MyTransparentFlutterActivity
import com.sijia.flutter.sijia_page_router_example.router.page.MyTransparentFlutterFragmentActivity
import com.sijia.flutter.sijia_page_router_example.webview.CustomWebViewActivity

internal object PageFactory {
    fun destination(request: SJPageRouteRequest, host: String): Class<out Activity>? {
        return when {
            request.isNative() -> nativeDestination(request, host)
            request.isFlutter() -> flutterDestination(request, host)
            request.isWeb() -> CustomWebViewActivity::class.java
            else -> null
        }
    }

    private fun nativeDestination(request: SJPageRouteRequest, host: String): Class<out Activity>? {
        val url = request.urlHeadPart
        return when {
            host == "nativeFragment" && (url == "sijia://native/test" || url == "sijia://native/pages/Test01") ->
                RouterNativeFragmentActivity::class.java

            url == "sijia://native/test" || url == "sijia://native/pages/Test01" ->
                RouterNativeActivity::class.java

            else -> null
        }
    }

    private fun flutterDestination(request: SJPageRouteRequest, host: String): Class<out Activity> =
        when (request.getString("activity", "")) {
            "MyFlutterActivity" -> MyFlutterActivity::class.java
            "MyFlutterFragmentActivity" -> MyFlutterFragmentActivity::class.java
            "MyTransparentFlutterActivity" -> MyTransparentFlutterActivity::class.java
            "MyTransparentFlutterFragmentActivity" -> MyTransparentFlutterFragmentActivity::class.java
            else -> when {
                host == "fragment" && request.config.pageBgClear == true -> MyTransparentFlutterFragmentActivity::class.java
                host == "fragment" -> RouterFragmentActivity::class.java
                request.config.pageBgClear == true -> MyTransparentFlutterActivity::class.java
                else -> MyFlutterActivity::class.java
            }
        }
}
