package com.sijia.flutter.sijia_page_router_example.router.page

import io.flutter.embedding.android.TransparencyMode

class MyTransparentFlutterFragmentActivity : MyFlutterFragmentActivity() {
    override fun fragmentTransparencyMode(): TransparencyMode = TransparencyMode.transparent
}
