package com.sijia.flutter.sijia_page_router_example.router

import android.app.Activity
import android.app.Application
import android.content.Intent
import android.os.Bundle
import androidx.fragment.app.FragmentActivity
import com.sijia.flutter.sijia_base_kit.utils.SJUrlUtils
import com.sijia.flutter.sijia_page_router.SJPageManager
import com.sijia.flutter.sijia_page_router.SJPageRouteBridge
import com.sijia.flutter.sijia_page_router.page.SJBasePage
import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest
import com.sijia.flutter.sijia_page_router_example.router.interceptor.WebWhiteList
import java.lang.ref.WeakReference

class PageRouter private constructor() : SJPageRouteBridge.PageRouteBridgeDelegate, Application.ActivityLifecycleCallbacks {
    fun interface RouteEvents {
        fun record(name: String, details: Map<String, @JvmSuppressWildcards Any>)
    }

    private val interceptors: List<IRouteInterceptor> = listOf(WebWhiteList.getInstance())
    private var resumedActivity = WeakReference<Activity>(null)
    private var events: RouteEvents? = null

    /**
     * 初始化
     */
    fun setup(application: Application, events: RouteEvents) {
        SJPageRouteBridge.delegate = this
        application.registerActivityLifecycleCallbacks(this)
        this.events = events
    }

    /**
     * 获取当前 Activity
     */
    fun currentActivity(): Activity? = resumedActivity.get()?.takeUnless { it.isFinishing || it.isDestroyed }

    override fun onActivityCreated(activity: Activity, state: Bundle?) {}

    override fun onActivityDestroyed(activity: Activity) {
        if (resumedActivity.get() === activity) resumedActivity.clear()
    }

    override fun onActivityStarted(activity: Activity) {}

    override fun onActivityStopped(activity: Activity) {}

    override fun onActivityResumed(activity: Activity) {
        resumedActivity = WeakReference(activity)
    }

    override fun onActivityPaused(activity: Activity) {}

    override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) {}


    /**
     * 打开页面
     */
    fun open(url: String, body: Map<String, Any>? = null) {
        open(if (body == null) SJPageRouteRequest(url) else SJPageRouteRequest(url, body))
    }

    override fun open(request: SJPageRouteRequest) {
        if (interceptors.any { it.intercept(request) }) return
        if (request.urlHeadPart == "sijia://native/main") {
            backToPageURL("sijia://flutter/main", false)
            return
        }

        val host = request.getString("androidHost", request.getString("hostKind", "activity"))
        val destination = PageFactory.destination(request, host) ?: return
        val activity = currentActivity()
            ?: throw IllegalStateException("No current Activity for ${request.url}")
        if (request.fromPageId.isNullOrEmpty()) {
            val visibleFragment = (activity as? FragmentActivity)?.supportFragmentManager?.fragments
                ?.lastOrNull { it is SJBasePage && it.isVisible } as? SJBasePage
            request.fromPageId = (visibleFragment ?: activity as? SJBasePage)?.pageId
        }

        events?.record(
            "android.route.open", mapOf(
                "url" to request.url, "androidHost" to host,
                "openStyle" to request.config.openStyle.value, "presentation" to "Android Activity"
            )
        )
        val intent = Intent(activity, destination).putExtra(SJBasePage.INTENT_PAGE_ROUTE_REQUEST, request)
        activity.startActivity(intent)
        if (request.config.hasOpenAnimation != true) activity.overridePendingTransition(0, 0)
    }

    override fun closeForPageURL(pageURL: String, animated: Boolean) {
        closeForPageList(listOf(pageURL), animated)
    }

    override fun closeForPageList(pageList: List<String>, animated: Boolean) {
        val targets = pageList.map(SJUrlUtils::urlWithoutQuery).filter { it.isNotEmpty() }.toSet()
        if (targets.isEmpty()) return
        for (page in SJPageManager.getAllPages()) {
            if (page.pageRouteRequest?.urlHeadPart in targets) {
                page.close(animated)
            }
        }
    }

    override fun backToPageURL(pageURL: String, animated: Boolean) {
        val target = SJUrlUtils.urlWithoutQuery(pageURL)
        if (target.isEmpty()) return

        val pages = SJPageManager.getAllPages()
        val targetIndex = pages.indexOfFirst { it.pageRouteRequest?.urlHeadPart == target }
        if (targetIndex < 0) return

        for (index in pages.lastIndex downTo targetIndex + 1) {
            val page = pages[index]
            // Activity 或 Fragment 重建时，同一个 ID 可能有多个实例。
            if (SJPageManager.getPage(page.pageId) === page) {
                page.close(animated)
            }
        }
    }

    override fun findForPageURL(pageURL: String): String? {
        val target = SJUrlUtils.urlWithoutQuery(pageURL)
        if (target.isEmpty()) return null
        return SJPageManager.getAllPages().lastOrNull { it.pageRouteRequest?.urlHeadPart == target }?.pageId
    }

    companion object {
        private val instance = PageRouter()

        @JvmStatic
        fun shared(): PageRouter = instance
    }
}
