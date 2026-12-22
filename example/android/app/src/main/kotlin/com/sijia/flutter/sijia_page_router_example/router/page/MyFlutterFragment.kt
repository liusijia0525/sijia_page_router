package com.sijia.flutter.sijia_page_router_example.router.page

import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import com.sijia.flutter.sijia_page_router.page.SJFlutterFragment

open class MyFlutterFragment : SJFlutterFragment() {
    companion object {
        private const val TAG = "MyFlutterFragment"
    }

    /**
     * 当前界面是否可见
     */
    private var isVisibleToUser = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun onDestroy() {
        super.onDestroy()
    }

    override fun onResume() {
        super.onResume()
        // onResume并不代表fragment可见
        // 如果是在viewpager里，就需要判断getUserVisibleHint，不在viewpager时，getUserVisibleHint默认为true
        // 如果是其它情况，就通过isHidden判断，因为show/hide时会改变isHidden的状态
        // 所以，只有当fragment原来是可见状态时，进入onResume就回调onVisible
        if (userVisibleHint && !isHidden) {
            onVisible()
        }
    }

    override fun onPause() {
        super.onPause()
        // onPause时也需要判断，如果当前fragment在viewpager中不可见，就已经回调过了，onPause时也就不需要再次回调onInvisible了
        // 所以，只有当fragment是可见状态时进入onPause才加调onInvisible
        if (userVisibleHint && !isHidden) {
            onInvisible()
        }
    }

    override fun onAttach(context: Context) {
        super.onAttach(context)
    }

    override fun onDetach() {
        super.onDetach()
    }

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        // getRenderTrack().onPageStart()
        return super.onCreateView(inflater, container, savedInstanceState).apply {
            this?.post {
                // getRenderTrack().onPageCreated(this@MyFlutterFragment)
            }
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
    }

    override fun setUserVisibleHint(isVisibleToUser: Boolean) {
        val change = isVisibleToUser != userVisibleHint
        super.setUserVisibleHint(isVisibleToUser)
        this.isVisibleToUser = isVisibleToUser
        // 在viewpager中，创建fragment时就会调用这个方法，但这时还没有resume，为了避免重复调用visible和invisible，
        // 只有当fragment状态是resumed并且初始化完毕后才进行visible和invisible的回调
        if (isResumed && change) {
            if (userVisibleHint) {
                onVisible()
            } else {
                onInvisible()
            }
        }
    }

    /**
     * 可见
     */
    private fun onVisible() {
//        startVisibleTime = System.currentTimeMillis()
//        when (getFragmentId()) {
//            // Tab01 -> MyMainActivity -> 空间概览 Flutter 页面
//            "Tab01" -> {
//                AnalyticsHelper.trackPageVisit("space_overview")
//            }
//            // "MainWorkbench" -> MyMainActivity -> 工作台 Flutter 页面
//            "MainWorkbench" -> {
//                AnalyticsHelper.trackPageVisit("main_workbench")
//            }
//            else -> {}
//        }
    }

    /**
     * 不可见
     */
    private fun onInvisible() {
        //       val duration = System.currentTimeMillis() - startVisibleTime
//        when (getFragmentId()) {
//            // Tab01 -> MyMainActivity -> 空间概览 Flutter 页面
//            "Tab01" -> {
//                AnalyticsHelper.trackPageLeave("space_overview", duration)
//            }
//            // "MainWorkbench" -> MyMainActivity -> 工作台 Flutter 页面
//            "MainWorkbench" -> {
//                AnalyticsHelper.trackPageLeave("main_workbench", duration)
//            }
//            else -> {}
//        }
    }

}