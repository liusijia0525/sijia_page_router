package com.sijia.flutter.sijia_page_router_example.router.page

import android.os.Bundle
import com.sijia.flutter.sijia_page_router.page.SJNativeActivity

open class MyNativeActivity : SJNativeActivity() {
    override fun onPostCreate(savedInstanceState: Bundle?) {
        super.onPostCreate(savedInstanceState)
        PageTypeBadge.install(this, "Native")
    }
}
