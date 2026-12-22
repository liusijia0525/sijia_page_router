package com.sijia.flutter.sijia_page_router_example.router.page

import com.sijia.flutter.sijia_page_router.page.SJFlutterFragmentActivity
import com.sijia.flutter.sijia_page_router_example.RouterFlutterFragment
import io.flutter.embedding.android.FlutterFragment
import io.flutter.embedding.android.TransparencyMode

open class MyFlutterFragmentActivity : SJFlutterFragmentActivity() {
    override fun createFlutterFragment(): FlutterFragment =
        RouterFlutterFragment.create(pageRouteRequest, fragmentTransparencyMode()).also {
            mFlutterFragment = it
        }

    protected open fun fragmentTransparencyMode(): TransparencyMode = TransparencyMode.opaque

    fun pageFragment(): RouterFlutterFragment? = mFlutterFragment as? RouterFlutterFragment
}
