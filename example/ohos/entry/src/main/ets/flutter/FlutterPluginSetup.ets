import { SJLogUtils as SJLog } from 'sijia_base_kit/src/main/ets/components/plugin/log/SJLogUtils'
import { common } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { SJLogInfo } from 'sijia_base_kit/src/main/ets/components/plugin/log/bridge/SJLogInfo'
import { SJLogBridge, SJLogDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/log/bridge/SJLogBridge'
import { SJCrashBridge, SJCrashDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/crash/bridge/SJCrashBridge'
import {
  SJNetworkBridge,
  SJNetworkDelegate,
} from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkBridge'
import { SJNetworkRequest } from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkRequest'
import {
  SJNetworkResponse,
  SJNetworkResponseCallback,
} from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkResponse'
import {
  SJNotificationBridge,
  SJNotificationDelegate
} from 'sijia_base_kit/src/main/ets/components/plugin/notification/bridge/SJNotificationBridge'
import {
  SJPlatformInfoBridge,
  SJPlatformInfoDelegate
} from 'sijia_base_kit/src/main/ets/components/plugin/platform_info/bridge/SJPlatformInfoBridge'
import { SJFileStorageManager } from 'sijia_base_kit/src/main/ets/components/plugin/file_storage/SJFileStorageManager'
import { PlatformInfo } from './platform_info/PlatformInfo'
import { DeviceInfo } from './platform_info/DeviceInfo'
import { UserInfo } from './platform_info/UserInfo'
import {
  SJMethodChannelRegistrar
} from 'sijia_invoke/src/main/ets/components/plugin/method_channel/SJMethodChannelRegistrar'
import {
  SJInvokeChannelRegistrar,
} from 'sijia_invoke/src/main/ets/components/plugin/invoke_channel/SJInvokeChannelRegistrar'
import { EnvConfigChannel } from './invoke_channel/EnvConfigChannel'
import { PageRouterChannel } from './invoke_channel/PageRouterChannel'
import { UserInfoChannel } from './method_channel/UserInfoChannel'
import { CommonChannel } from './method_channel/CommonChannel'
import { FileStorageChannel } from './method_channel/FileStorageChannel'
import { PageRouter } from '../base/router/PageRouter'
import { PageRouteChannel } from './method_channel/PageRouteChannel'
import { RouteTestChannel } from './RouteTestChannel'

const TAG: string = 'PageRouter'
const TAG1: string = 'FlutterPluginSetup'

export class FlutterPluginSetup {
  // 首次加载
  private static isFirstLoad: boolean = true

  /** 初始化 **/
  static setup(context: common.Context): void {
    if (FlutterPluginSetup.isFirstLoad) {
      FlutterPluginSetup.isFirstLoad = false
      PageRouter.install()
      FlutterPluginSetup.setupLog(context)
      FlutterPluginSetup.setupCrash(context)
      FlutterPluginSetup.setupFileStorage(context)
      FlutterPluginSetup.setupNetwork(context)
      FlutterPluginSetup.setupNotification(context)
      FlutterPluginSetup.setupPlatformInfo(context)
      FlutterPluginSetup.setupImage(context)
      FlutterPluginSetup.setupMethodChannel(context)
      FlutterPluginSetup.setupInvokeChannel(context)
      FlutterPluginSetup.setupFluwxPlugin(context)
    }
  }

  /** 日志 & 埋点 **/
  static setupLog(context: common.Context): void {
    SJLogBridge.delegate = new FlutterLogDelegate()
  }

  /** 崩溃异常 **/
  static setupCrash(context: common.Context): void {
    SJCrashBridge.delegate = new FlutterCrashDelegate()
  }

  /** 文件存储 **/
  static setupFileStorage(context: common.Context): void {
    SJFileStorageManager.initModuleConfig(context)
  }

  /** 网络 **/
  static setupNetwork(context: common.Context): void {
    SJNetworkBridge.delegate = new FlutterNetworkDelegate()
  }

  /** 广播 **/
  static setupNotification(context: common.Context): void {
    SJNotificationBridge.delegate = new FlutterNotificationDelegate()
  }

  /** 平台信息 **/
  static setupPlatformInfo(context: common.Context): void {
    PlatformInfo.initialize(context)
    DeviceInfo.initialize(context)
    SJPlatformInfoBridge.delegate = new FlutterPlatformInfoDelegate()
  }

  /** 图片 **/
  static setupImage(context: common.Context): void {

  }

  /** 方法调用 **/
  static setupMethodChannel(context: common.Context): void {
    SJMethodChannelRegistrar.addMethodChannel(new CommonChannel(context))
    SJMethodChannelRegistrar.addMethodChannel(new UserInfoChannel(context))
    SJMethodChannelRegistrar.addMethodChannel(new FileStorageChannel(context))
    SJMethodChannelRegistrar.addMethodChannel(new PageRouteChannel(context))
    SJMethodChannelRegistrar.addMethodChannel(RouteTestChannel.shared(context))
  }

  /** FFI调用 **/
  static setupInvokeChannel(context: common.Context): void {
    SJInvokeChannelRegistrar.addInvokeChannel(new EnvConfigChannel())
    SJInvokeChannelRegistrar.addInvokeChannel(new PageRouterChannel(context))
  }

  /** 微信 **/
  static setupFluwxPlugin(context: common.Context): void {

  }
}

class FlutterLogDelegate implements SJLogDelegate {
  /**
   * Flutter 日志
   */
  log(logInfo: SJLogInfo): void {
    let tags = '[PageRouter]'
    if (logInfo.tag.length > 0 && logInfo.tag !== 'PageRouter') {
      tags += `[${logInfo.tag}]`
    }
    for (const tag of [logInfo.tag1, logInfo.tag2, logInfo.tag3]) {
      if (tag.length > 0) {
        tags += `[${tag}]`
      }
    }
    const message = `${tags}::${logInfo.msg}` + (logInfo.extra.length > 0 ? `, extra= ${logInfo.extra}` : '')
    if (logInfo.level === 0) {
      hilog.debug(0x0000, 'PageRouter', '%{public}s', message)
    } else if (logInfo.level === 1) {
      hilog.info(0x0000, 'PageRouter', '%{public}s', message)
    } else if (logInfo.level === 2) {
      hilog.error(0x0000, 'PageRouter', '%{public}s', message)
    } else {
      hilog.error(0x0000, 'PageRouter', '%{public}s, level= %{public}s', message, logInfo.level.toString())
    }
  }

  /**
   * Flutter 埋点
   */
  ut(event: string, extra: Map<Object, Object> | null, config: Map<Object, Object> | null): void {
    hilog.info(0x0000, 'PageRouter', '[PageRouter][FlutterPluginSetup]::ut() %{public}s', event + ', ' + extra + ', ' + config)
  }
}

class FlutterCrashDelegate implements SJCrashDelegate {
  /**
   * Flutter 异常
   */
  crash(exception: string, stack: string): void {
    SJLog.i('crash() ' + String(exception), null, TAG, TAG1)
    SJLog.i('crash() ' + String(stack), null, TAG, TAG1)
  }
}

class FlutterNetworkDelegate implements SJNetworkDelegate {
  /**
   * 请求网络
   *
   * @param requestDO        请求参数
   * @param responseCallback 响应回调
   */
  request(requestDO: SJNetworkRequest, responseCallback: SJNetworkResponseCallback): void {
    SJLog.i('request() ' + String(requestDO.toString()), null, TAG, TAG1)
    let data: Map<Object, Object> = new Map()
    data.set('a1', '123')
    data.set('b2', '456')
    let responseDO: SJNetworkResponse = SJNetworkResponse.data(data)
    responseCallback(responseDO)
  }

  /**
   * 请求网络
   *
   * @param requestId 请求ID
   */
  cancelRequestId(requestId: string): void {
    SJLog.i('cancelRequestId() ' + String(requestId), null, TAG, TAG1)
  }

  /**
   * 网络是否可用
   */
  isAvailable(): boolean {
    return true
  }

  /**
   * 网络状态
   *
   * @return 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
   */
  networkState(): number {
    return 1
  }
}

class FlutterNotificationDelegate implements SJNotificationDelegate {
  /**
   * 收到 Flutter 事件
   *
   * @param name 事件名词
   * @param info 事件内容
   */
  receiveEventFromFlutter(name: string, info: Map<Object, Object> | null): void {
    SJLog.i('receiveEventFromFlutter() ' + String(name), null, TAG, TAG1)
  }
}

class FlutterPlatformInfoDelegate implements SJPlatformInfoDelegate {
  getPlatformInfo(): Map<Object, Object> {
    const info = this.getDeviceInfo()
    info.set('isDebug', PlatformInfo.isDebug())
    info.set('sessionId', DeviceInfo.sessionId())
    info.set('deviceId', DeviceInfo.deviceId())
    info.set('appId', PlatformInfo.appId())
    info.set('appName', PlatformInfo.appName())
    info.set('appVersionName', PlatformInfo.appVersionName())
    info.set('appVersionCode', PlatformInfo.appVersionCode())
    info.set('flutterVersion', PlatformInfo.flutterVersion())
    info.set('channel', PlatformInfo.channel())
    info.set('serverEnv', PlatformInfo.serverEnv())
    info.set('appBuildUser', PlatformInfo.appBuildUser())
    info.set('appBuildBranch', PlatformInfo.appBuildBranch())
    info.set('appBuildTime', PlatformInfo.appBuildTime())
    return info
  }

  getDeviceInfo(): Map<Object, Object> {
    const info: Map<Object, Object> = new Map<Object, Object>()
    info.set('deviceBrand', DeviceInfo.deviceBrand())
    info.set('deviceModel', DeviceInfo.deviceModel())
    info.set('systemName', DeviceInfo.systemName())
    info.set('systemVersion', DeviceInfo.systemVersion())
    info.set('idfv', DeviceInfo.idfv() ?? '')
    return info
  }

  getUserInfo(): Map<Object, Object> {
    return UserInfo.shared().toMap()
  }

  updateUserInfo(info: Map<Object, Object> | null): void {
    if (!(info instanceof Map)) {
      return
    }
    const wrapper: Map<Object, Object> = new Map<Object, Object>()
    wrapper.set('userInfo', info)
    UserInfo.shared().update(wrapper)
  }
}
