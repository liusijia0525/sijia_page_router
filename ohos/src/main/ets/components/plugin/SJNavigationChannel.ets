import { UIAbility } from '@kit.AbilityKit'
import hiTraceMeter from '@ohos.hiTraceMeter'
import { FlutterEngine, FlutterManager, MethodCall, MethodCallHandler, MethodResult } from '@ohos/flutter_ohos'
import { SJPageRouteLog as SJLog } from './utils/SJPageRouteLog'

const TAG = 'SJNavigationChannel'

/**
 * HarmonyOS 专用兼容补丁（flutter_ohos 3.35.7），不参与路由栈管理。
 * Android、iOS、macOS 不使用这套基于 windowId 的原生页面变化通知，无需此补丁。
 *
 * SDK 默认处理器有两个问题：
 * 1. 将无参数的 selectSingleEntryHistory 和 selectMultiEntryHistory 当作页面更新，
 *    导致 notifyPageChanged 从空参数读取 uri。这里直接应答，仅对 routeInformationUpdated 上报 URI。
 * 2. 共享引擎使用 ApplicationContext，无法据此定位当前 Ability 的窗口。这里随宿主切换
 *    更新绑定，从当前 Ability 获取 windowId；窗口就绪后补发最新 URI。
 *
 * 仅对路由插件管理的引擎，在宿主代理分发积压消息前替换 flutter/navigation 的默认处理器。
 * 保留 NotifyPageChanged 通知和 reportNavigatorActivity 的 push/pop 性能追踪。
 * 升级 SDK 时需核对通道协议变化。待默认处理器能正确应答无参数消息，且共享引擎切换
 * 宿主后仍能通知正确窗口，回归验证通过后即可移除本类及 attach、detach、windowReady 调用。
 */
export class SJNavigationChannel implements MethodCallHandler {
  private static channels = new WeakMap<FlutterEngine, SJNavigationChannel>()
  private engine: WeakRef<FlutterEngine>
  private ability: WeakRef<UIAbility> | null = null
  private pendingUri: string | null = null

  private constructor(engine: FlutterEngine) {
    this.engine = new WeakRef(engine)
  }

  static attach(engine: FlutterEngine, ability: UIAbility): void {
    let handler = SJNavigationChannel.channels.get(engine)
    if (!handler) {
      const channel = engine.getNavigationChannel()
      if (!channel) {
        return
      }
      handler = new SJNavigationChannel(engine)
      channel.setMethodCallHandler(handler)
      SJNavigationChannel.channels.set(engine, handler)
    }
    handler.ability = new WeakRef(ability)
    handler.flush()
  }

  static detach(engine: FlutterEngine): void {
    const handler = SJNavigationChannel.channels.get(engine)
    if (handler) {
      handler.ability = null
      handler.pendingUri = null
    }
  }

  static windowReady(engine: FlutterEngine | null): void {
    if (engine) {
      SJNavigationChannel.channels.get(engine)?.flush()
    }
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    switch (call.method) {
      case 'selectSingleEntryHistory':
      case 'selectMultiEntryHistory':
        // Browser history mode has no effect on the native window.
        result.success(null)
        return
      case 'routeInformationUpdated': {
        const uri: Object | null = call.args instanceof Map ? call.argument('uri') : null
        if (typeof uri !== 'string') {
          result.error('invalid_route_information', 'Expected a string uri.', null)
          return
        }
        this.pendingUri = uri
        this.flush()
        result.success(null)
        return
      }
      case 'reportNavigatorActivity': {
        const activity: Object | null = call.args instanceof Map ? call.argument('activity') : null
        const status: Object | null = call.args instanceof Map ? call.argument('status') : null
        if ((activity !== 'push' && activity !== 'pop') || (status !== 'start' && status !== 'finish')) {
          result.error('invalid_navigator_activity', 'Invalid activity or status.', null)
          return
        }
        const trace = activity === 'push' ? 'flutter::NAVIGATOR_PUSH' : 'flutter::NAVIGATOR_POP'
        if (status === 'start') {
          hiTraceMeter.startTrace(trace, 0)
        } else {
          hiTraceMeter.finishTrace(trace, 0)
        }
        result.success(null)
        return
      }
      default:
        result.notImplemented()
    }
  }

  private flush(): void {
    const uri = this.pendingUri
    const ability = this.ability?.deref()
    const napi = this.engine.deref()?.getFlutterNapi()
    if (uri === null || !ability || !napi?.isAttached()) {
      return
    }
    // A shared engine has an ApplicationContext, not the current window's context.
    try {
      const stage = FlutterManager.getInstance().getWindowStage(ability)
      const windowId = stage?.getMainWindowSync()?.getWindowProperties()?.id
      if (!windowId) {
        return
      }
      this.pendingUri = null
      const code = napi.NotifyPageChanged(uri, uri.length, windowId)
      if (code === 0) {
        SJLog.d(`NotifyPageChanged success, windowId: ${windowId}`, null, 'PageRouter', TAG)
      } else {
        SJLog.e(`NotifyPageChanged failed, windowId: ${windowId}, code: ${code}`, null, 'PageRouter', TAG)
      }
    } catch (error) {
      SJLog.e('NotifyPageChanged failed', error, 'PageRouter', TAG)
    }
  }
}
