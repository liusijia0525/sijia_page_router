package com.sijia.flutter.sijia_page_router_example.flutter

import android.content.Context
import com.sijia.flutter.sijia_page_router.SJFlutterEngineManager as RouterEngineManager
import com.sijia.flutter.sijia_page_router.SJPageRoutePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.GeneratedPluginRegistrant

/**
 * Registers application plugins once for each engine, including the shared engine.
 */
object FlutterEngineManager {
    @JvmStatic
    fun makeEngine(context: Context, initialRoute: String): FlutterEngine {
        val manager = RouterEngineManager.shared()
        val engine = if (manager.useSharedEngine()) {
            manager.sharedEngine(context)
        } else {
            manager.makeEngine(context, initialRoute)
        }
        if (!engine.plugins.has(SJPageRoutePlugin::class.java)) {
            try {
                GeneratedPluginRegistrant.registerWith(engine)
            } catch (failure: RuntimeException) {
                engine.destroy()
                throw failure
            } catch (failure: Error) {
                engine.destroy()
                throw failure
            }
        }
        return engine
    }
}
