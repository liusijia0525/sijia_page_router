package com.sijia.flutter.sijia_page_router_example

import android.app.Application
import android.os.Build
import android.util.Log
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.ProcessLifecycleOwner
import com.sijia.flutter.sijia_base_kit.plugin.crash.bridge.SJCrashBridge
import com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStorageManager
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogBridge
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogInfo
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkBridge
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkRequest
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkResponse
import com.sijia.flutter.sijia_base_kit.plugin.notification.bridge.SJNotificationBridge
import com.sijia.flutter.sijia_base_kit.plugin.platform_info.SJPlatformInfoUtils
import com.sijia.flutter.sijia_base_kit.plugin.platform_info.bridge.SJPlatformInfoBridge
import com.sijia.flutter.sijia_base_kit.utils.InMainThread
import com.sijia.flutter.sijia_base_kit_example.base.device.DeviceInfo
import com.sijia.flutter.sijia_base_kit_example.base.platform.PlatformInfo
import com.sijia.flutter.sijia_base_kit_example.base.user.UserInfo
import com.sijia.flutter.sijia_base_kit_example.utils.LogUtils
import com.sijia.flutter.sijia_base_kit_example.utils.NetworkUtils
import com.sijia.flutter.sijia_invoke.invoke_channel.SJInvokeChannelRegistrar
import com.sijia.flutter.sijia_invoke.invoke_channel.test_handler.SJInvokeChannelTestHandler
import com.sijia.flutter.sijia_invoke.method_channel.SJMethodChannelRegistrar
import com.sijia.flutter.sijia_invoke.method_channel.test_handler.SJMethodChannelTestHandler
import com.sijia.flutter.sijia_page_router_example.router.PageRouter

/** Keeps only application-scoped test metadata across Activity.recreate(). */
class MyApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        init(this)
        RouteTestChannel.initialize(this)
        val routeTestChannel = RouteTestChannel.shared()
        PageRouter.shared().setup(this, routeTestChannel::event)
        SJMethodChannelRegistrar.addMethodChannel(SJMethodChannelTestHandler())
        SJMethodChannelRegistrar.addMethodChannel(routeTestChannel)
        SJInvokeChannelRegistrar.addInvokeChannel(SJInvokeChannelTestHandler())
    }

    companion object {
        private const val TAG = "RouterTestApp"
        private var appLifecycleObserver: LifecycleEventObserver? = null

        @JvmStatic
        fun init(application: Application) {
            setupLog()
            setupCrash()
            SJFileStorageManager.initModuleConfig(application.applicationContext)
            setupNetwork()
            setupNotification()
            setupPlatformInfo(application)
        }

        private fun setupLog() {
            SJLogBridge.delegate = object : SJLogBridge.SJLogDelegate {
                override fun log(logInfo: SJLogInfo) {
                    with(logInfo) {
                        when (logLevel) {
                            SJLogInfo.SJLogLevel.Debug -> LogUtils.d(msg, extra, tag, tag1, tag2, tag3)
                            SJLogInfo.SJLogLevel.Info -> LogUtils.i(msg, extra, tag, tag1, tag2, tag3)
                            SJLogInfo.SJLogLevel.Error -> LogUtils.e(msg, extra, tag, tag1, tag2, tag3)
                            null -> Unit
                        }
                    }
                }

                override fun ut(event: String, extra: Map<String, Any>, config: Map<String, Any>) {
                    LogUtils.d(event, extra.toString(), "sijia_base_kit", "ut")
                }
            }
        }

        private fun setupCrash() {
            SJCrashBridge.delegate = SJCrashBridge.SJCrashDelegate { exception, stack ->
                Log.d("FCrash", exception)
                Log.d("FCrash", stack)
            }
        }

        private fun setupNetwork() {
            SJNetworkBridge.delegate = object : SJNetworkBridge.SJNetworkDelegate {
                override fun request(
                    requestDO: SJNetworkRequest,
                    responseCallback: SJNetworkBridge.SJNetworkResponseCallback,
                ) {
                    try {
                        responseCallback.result(SJNetworkResponse.data(requestDO.body))
                    } catch (error: Exception) {
                        error.printStackTrace()
                        responseCallback.result(SJNetworkResponse.error("接口请求异常!"))
                    }
                }

                override fun cancelRequestId(requestId: String?) {
                    Log.d(TAG, "cancelRequestId: requestId=$requestId")
                }

                override fun isAvailable(): Boolean = NetworkUtils.isNetworkAvailable()

                override fun networkState(): Int = NetworkUtils.getNetworkStatus().type
            }
        }

        private fun setupNotification() {
            SJNotificationBridge.delegate = SJNotificationBridge.SJNotificationDelegate { _, _ ->
                // 示例未接入业务通知分发。
            }
        }

        private fun setupPlatformInfo(application: Application) {
            PlatformInfo.initialize(application)
            DeviceInfo.initialize(application)
            SJPlatformInfoBridge.delegate = object : SJPlatformInfoBridge.SJPlatformInfoDelegate {
                override fun getPlatformInfo(): MutableMap<Any?, Any?> = getDeviceInfo().apply {
                    put("isDebug", PlatformInfo.isDebug())
                    put("sessionId", DeviceInfo.sessionId())
                    put("deviceId", DeviceInfo.deviceId())
                    put("appId", PlatformInfo.appId())
                    put("appName", PlatformInfo.appName())
                    put("appVersionName", PlatformInfo.appVersionName())
                    put("appVersionCode", PlatformInfo.appVersionCode())
                    put("flutterVersion", PlatformInfo.flutterVersion())
                    put("channel", PlatformInfo.channel())
                    put("serverEnv", PlatformInfo.serverEnv())
                    put("appBuildUser", PlatformInfo.appBuildUser())
                    put("appBuildBranch", PlatformInfo.appBuildBranch())
                    put("appBuildTime", PlatformInfo.appBuildTime())
                }

                override fun getDeviceInfo(): MutableMap<Any?, Any?> = hashMapOf(
                    "deviceBrand" to Build.BRAND.orEmpty(),
                    "deviceModel" to Build.MODEL.orEmpty(),
                    "systemName" to "Android",
                    "systemVersion" to Build.VERSION.RELEASE.orEmpty(),
                )

                override fun getUserInfo(): Map<Any?, Any?> = HashMap(UserInfo.shared().toMap())

                override fun updateUserInfo(info: Map<Any?, Any?>?) {
                    if (info != null) {
                        UserInfo.shared().update(mapOf("userInfo" to info))
                    }
                }
            }

            InMainThread.run {
                if (appLifecycleObserver != null) return@run

                val lifecycle = ProcessLifecycleOwner.get().lifecycle
                val observer = LifecycleEventObserver { _, event ->
                    when (event) {
                        Lifecycle.Event.ON_START -> SJPlatformInfoUtils.appEnterForeground()
                        Lifecycle.Event.ON_STOP -> SJPlatformInfoUtils.appEnterBackground()
                        else -> Unit
                    }
                }

                try {
                    // 已在前台时 addObserver 会补发 ON_START；失焦的 ON_PAUSE 不代表后台。
                    appLifecycleObserver = observer
                    lifecycle.addObserver(observer)
                    val state = lifecycle.currentState
                    if (state == Lifecycle.State.STARTED || state == Lifecycle.State.RESUMED) {
                        SJPlatformInfoUtils.appEnterForeground()
                    } else {
                        SJPlatformInfoUtils.appEnterBackground()
                    }
                } catch (error: RuntimeException) {
                    appLifecycleObserver = null
                    lifecycle.removeObserver(observer)
                    throw error
                }
            }
        }
    }
}
