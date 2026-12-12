package com.sijia.flutter.sijia_page_router_example.router.interceptor

import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest
import com.sijia.flutter.sijia_page_router_example.router.IRouteInterceptor
import java.net.URI
import java.net.URISyntaxException

class WebWhiteList private constructor() : IRouteInterceptor {
    override fun intercept(request: SJPageRouteRequest): Boolean =
        request.isWeb() && interceptURL(routeUrl(request))

    fun interceptURL(value: String?): Boolean {
        if (value.isNullOrEmpty()) return true
        val url = try {
            URI(value)
        } catch (_: URISyntaxException) {
            return true
        }
        return url.host == null || whiteListPatterns.none { it.containsMatchIn(value) }
    }

    companion object {
        private val instance = WebWhiteList()

        // 白名单（正则）
        private val whiteListPatterns = listOf(
            Regex("^https?://(?:[a-z0-9-]+\\.)*sijia\\.com(?::[0-9]+)?(?=[/?#]|$)", RegexOption.IGNORE_CASE)
        )

        @JvmStatic
        fun getInstance(): WebWhiteList = instance

        @JvmStatic
        fun routeUrl(request: SJPageRouteRequest): String =
            if (request.urlHeadPart == "sijia://web") request.getString("url", "") else request.url
    }
}
