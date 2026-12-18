import { SJPageRouteLog as SJLog } from './utils/SJPageRouteLog'
import {
  FlutterPlugin,
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  EventChannel,
  FlutterEngine,
  FlutterEngineCache,
} from '@ohos/flutter_ohos'
import { EventSink, StreamHandler } from '@ohos/flutter_ohos/src/main/ets/plugin/common/EventChannel'
import { EngineLifecycleListener } from '@ohos/flutter_ohos/src/main/ets/embedding/engine/FlutterEngine'
import { SJClosedEventHandler } from 'sijia_base_kit'
import {
  SJMapParser, SJMethodParser,
} from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey'
import { SJBasePage, SJPageRouteRequest, SJPageManager } from './SJPageManager'
import { SJPageRouteBridge } from './SJPageRouteBridge'
import { SJFlutterNavigator } from './page/SJFlutterNavigator'
import { SJFlutterEngineManager } from './SJFlutterEngineManager'
import SJFlutterAbility from './page/SJFlutterAbility'
import SJFlutterEntry from './page/SJFlutterEntry'

const TAG: string = 'PageRouter'
const TAG1: string = 'SJPageRoutePlugin'

// FlutterView 解绑后，Harmony 的 EGL 线程还可能处理最后一帧。给独立引擎
// 留出一个事件循环窗口，避免 engine.destroy() 与 Surface 回收并发执行。
const INDEPENDENT_ENGINE_RELEASE_DELAY: number = 1000

const navigatorMethods: Set<string> = new Set<string>([
  'FlutterNavigator-didPush',
  'FlutterNavigator-didPop',
  'FlutterNavigator-didRemove',
  'FlutterNavigator-didReplace',
  'FlutterNavigator-didStartUserGesture',
  'FlutterNavigator-didStopUserGesture',
])

class SJClosedMethodHandler implements MethodCallHandler {
  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'acknowledgeDestroy') {
      result.error('sijia_page_router_plugin_detached', 'SJPageRoutePlugin has detached.', null)
    } else {
      result.notImplemented()
    }
  }
}

/** SJPageRoutePlugin **/
export default class SJPageRoutePlugin implements FlutterPlugin, MethodCallHandler {
  private static closedMethods: MethodCallHandler = new SJClosedMethodHandler()
  private binding: FlutterPluginBinding | null = null
  private methodChannel: MethodChannel | null = null
  private eventChannel: EventChannel | null = null
  private eventSink: SJPageEventSink | null = null
  private pendingDestroy: Map<string, SJPendingDestroy> = new Map()
  private sharedCreatedPages: Set<string> = new Set()
  private retainedSharedPages: Set<string> = new Set()

  getUniqueClassName(): string {
    return 'SJPageRoutePlugin'
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    if (this.binding === binding) {
      return
    }
    this.closeChannels()
    this.binding = binding
    this.eventSink = new SJPageEventSink()
    this.methodChannel = new MethodChannel(binding.getBinaryMessenger(), 'SijiaPageMethodChannel')
    this.methodChannel.setMethodCallHandler(this)
    this.eventChannel = new EventChannel(binding.getBinaryMessenger(), 'SijiaPageEventChannel')
    this.eventChannel.setStreamHandler(this.eventSink)
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    if (this.binding === binding) {
      this.pendingDestroy.clear()
      this.sharedCreatedPages.clear()
      this.retainedSharedPages.clear()
      this.closeChannels()
    }
  }

  private closeChannels(): void {
    const binding = this.binding
    const methods = this.methodChannel
    const events = this.eventChannel
    const sink = this.eventSink
    this.binding = null
    this.methodChannel = null
    this.eventChannel = null
    this.eventSink = null
    methods?.setMethodCallHandler(SJPageRoutePlugin.closedMethods)
    if (binding !== null && events !== null) {
      events.setStreamHandler(null)
      SJClosedEventHandler.install(binding, 'SijiaPageEventChannel')
    }
    sink?.close()
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method == 'getPlatformVersion') {
      result.success('OpenHarmony ^ ^ ')
    } else if (call.method == 'sendPageRouteRespond') {
      this.flutterSendPageRouteRespond(call, result)
    } else if (call.method == 'getPageInfo') {
      this.getPageInfo(call, result)
    } else if (call.method == 'getHostPageInfo') {
      this.getHostPageInfo(call, result)
    } else if (call.method == 'open') {
      this.open(call, result)
    } else if (call.method == 'close') {
      this.closeForPageId(call, result)
    } else if (call.method == 'closeForPageURL') {
      this.closeForPageURL(call, result)
    } else if (call.method == 'closeForPageList') {
      this.closeForPageList(call, result)
    } else if (call.method == 'backToPageURL') {
      this.backToPageURL(call, result)
    } else if (call.method == 'findForPageURL') {
      this.findForPageURL(call, result)
    } else if (call.method == 'acknowledgeDestroy') {
      this.acknowledgeDestroy(call, result)
    } else if (navigatorMethods.has(call.method)) {
      this.flutterRouteEvent(call, result)
    } else {
      SJLog.e('notImplemented(), method=' + call.method, null, TAG, TAG1)
      result.notImplemented()
    }
  }

  getFlutterNavigator(): SJFlutterNavigator | null {
    return SJPageManager.getFlutterHostPageForPlugin(this)?.getFlutterNavigator() ?? null
  }

  private getPageInfo(call: MethodCall, result: MethodResult): void {
    const pageId = SJMethodParser.getString(call, 'pageId') ?? ''
    this.sendPageInfo(SJPageManager.getPage(pageId), result)
  }

  private getHostPageInfo(call: MethodCall, result: MethodResult): void {
    const flutterPageId = SJMethodParser.getString(call, 'pageId') ?? ''
    this.sendPageInfo(SJPageManager.getHostPage(flutterPageId), result)
  }

  private sendPageInfo(page: SJBasePage | null, result: MethodResult): void {
    const request = page?.getPageRouteRequest()
    const info: Map<Object, Object> = new Map()
    if (page && request) {
      info.set('pageId', page.getPageId())
      info.set('pageRouteRequest', request.toMap())
    }
    result.success(info)
  }

  /**
   * 发送通知到Flutter
   * */
  sendEventToFlutter(name: string, info: Map<Object, Object>) {
    SJLog.d('sendEventToFlutter(), name= ' + name, info, TAG, TAG1)
    this.eventSink?.sendEventToFlutter(name, info)
  }

  /**
   * 返回数据
   * */
  private flutterSendPageRouteRespond(call: MethodCall, result: MethodResult): void {
    SJLog.d('flutterSendPageRouteRespond()', SJMethodParser.toJson(call), TAG, TAG1)
    const name: string = SJMethodParser.getString(call, 'name') ?? ''
    const info: Map<Object, Object> = SJMethodParser.getMap(call, 'info')
    const pageRouteRequestMap: Map<Object, Object> = SJMethodParser.getMap(call, 'pageRouteRequest')
    const pageRouteRequest: SJPageRouteRequest = SJPageRouteRequest.fromMap(pageRouteRequestMap)
    if (name.length > 0 && pageRouteRequest.fromPageId) {
      const page = SJPageManager.getPage(pageRouteRequest.fromPageId) ??
        SJPageManager.getHostPage(pageRouteRequest.fromPageId)
      if (page) {
        page.onResult(name, info, pageRouteRequest)
        result.success(true)
        return
      } else {
        SJLog.d('flutterSendPageRouteRespond(), page is null', SJMethodParser.toJson(call), TAG, TAG1)
      }
    } else {
      SJLog.d('flutterSendPageRouteRespond(), pageRouteRequest.fromPageId is null', SJMethodParser.toJson(call), TAG,
        TAG1)
    }
    result.success(false)
  }

  /**
   * 打开页面
   * */
  private open(call: MethodCall, result: MethodResult): void {
    SJLog.d('open()', SJMethodParser.toJson(call), TAG, TAG1)
    const map: Map<Object, Object> = SJMethodParser.args(call)
    const pageRouteRequest: SJPageRouteRequest = SJPageRouteRequest.fromMap(map)
    if (SJPageRouteBridge.delegate != null) {
      SJPageRouteBridge.delegate.openPage(pageRouteRequest)
      result.success(true)
    } else {
      SJLog.e('flutterOpenPage()', 'SJPageRouteBridge.delegate is null', TAG, TAG1)
      result.success(false)
    }
  }

  /**
   * 关闭当前页面
   * */
  private closeForPageId(call: MethodCall, result: MethodResult): void {
    SJLog.d('closeForPageId()', SJMethodParser.toJson(call), TAG, TAG1)
    const pageId = SJMethodParser.getString(call, 'pageId') ?? ''
    const animated = SJMethodParser.getBoolean(call, 'animated') ?? true
    const page = SJPageManager.getPage(pageId)
    try {
      if (page) {
        page.close(animated)
      }
    } catch (error) {
      SJLog.e('flutterClosePage()', error, TAG, TAG1)
      result.error('sijia_page_router_close_failed', String(error), null)
      return
    }
    result.success(true)
  }

  /**
   * 关闭指定页面
   * */
  private closeForPageURL(call: MethodCall, result: MethodResult): void {
    const pageURL = SJMethodParser.getString(call, 'pageURL') ?? ''
    const animated = SJMethodParser.getBoolean(call, 'animated') ?? true
    const delegate = SJPageRouteBridge.delegate
    try {
      if (delegate?.closeForPageURL) {
        delegate.closeForPageURL(pageURL, animated)
      } else {
        SJPageManager.closeForPageList([pageURL], animated)
      }
    } catch (error) {
      result.error('sijia_page_router_close_failed', String(error), null)
      return
    }
    result.success(true)
  }

  /**
   * 关闭多个页面
   */
  private closeForPageList(call: MethodCall, result: MethodResult): void {
    const input = SJMethodParser.args(call).get('pageList')
    if (!Array.isArray(input)) {
      result.error('sijia_page_router_invalid_arguments', 'pageList must be an array of strings.', null)
      return
    }
    const urls: string[] = []
    for (const item of input as Object[]) {
      if (typeof item !== 'string') {
        result.error('sijia_page_router_invalid_arguments', 'pageList must be an array of strings.', null)
        return
      }
      urls.push(item)
    }
    const animated = SJMethodParser.getBoolean(call, 'animated') ?? true
    const delegate = SJPageRouteBridge.delegate
    try {
      if (delegate?.closeForPageList) {
        delegate.closeForPageList(urls, animated)
      } else {
        SJPageManager.closeForPageList(urls, animated)
      }
    } catch (error) {
      result.error('sijia_page_router_close_failed', String(error), null)
      return
    }
    result.success(true)
  }

  /**
   * 返回到某个页面
   */
  private backToPageURL(call: MethodCall, result: MethodResult): void {
    const pageURL = SJMethodParser.getString(call, 'pageURL') ?? ''
    const animated = SJMethodParser.getBoolean(call, 'animated') ?? true
    const delegate = SJPageRouteBridge.delegate
    try {
      if (delegate?.backToPageURL) {
        delegate.backToPageURL(pageURL, animated)
      } else {
        SJPageManager.backToPageURL(pageURL, animated)
      }
    } catch (error) {
      result.error('sijia_page_router_close_failed', String(error), null)
      return
    }
    result.success(true)
  }

  /**
   * 查找页面，返回最近匹配页面的 ID。
   */
  private findForPageURL(call: MethodCall, result: MethodResult): void {
    const pageURL = SJMethodParser.getString(call, 'pageURL') ?? ''
    const delegate = SJPageRouteBridge.delegate
    if (delegate?.findForPageURL) {
      result.success(delegate.findForPageURL(pageURL))
    } else {
      result.success(SJPageManager.findForPageURL(pageURL)?.getPageId() ?? '')
    }
  }

  /**
   * 页面创建
   * */
  public onCreateToFlutter(pageId: string, request: SJPageRouteRequest): void {
    if (SJFlutterEngineManager.isSharedEngine(SJPageManager.engine(pageId)) &&
      this.sharedCreatedPages.has(pageId)) {
      return
    }
    if (SJFlutterEngineManager.isSharedEngine(SJPageManager.engine(pageId))) {
      this.sharedCreatedPages.add(pageId)
    }
    SJLog.d(`onCreateToFlutter(${pageId})`, null, TAG, TAG1)
    const event: Map<Object, Object> = new Map()
    event.set('pageId', pageId)
    event.set('pageRouteRequest', request.toMap())
    this.sendEventToFlutter('onCreate', event)
  }

  /**
   * 页面销毁
   * */
  public onDestroyToFlutter(pageId: string, engine: FlutterEngine | null = null, destroyEngine: boolean = true,
    engineCacheId: string | null = null): boolean {
    this.sharedCreatedPages.delete(pageId)
    this.retainedSharedPages.delete(pageId)
    if (engine && pageId.length > 0) {
      const previous = this.pendingDestroy.get(pageId)
      if (previous) {
        return previous.engine === engine
      }
      if (engine.getPlugins()?.get(this.getUniqueClassName()) !== this || SJPageManager.engine(pageId) !== engine) {
        return false
      }
      const pending = new SJPendingDestroy(pageId, engine, destroyEngine, engineCacheId)
      this.pendingDestroy.set(pageId, pending)
      pending.listener = new SJReleaseListener(pending, () => this.scheduleRelease(pending))
      engine.addEngineLifecycleListener(pending.listener)
      pending.timeout = setTimeout(() => {
        if (this.pendingDestroy.get(pageId) === pending && !pending.engineDestroying) {
          SJLog.d(`onDestroy acknowledgement timed out: ${pageId}`, null, TAG, TAG1)
          pending.confirmed = true
          this.scheduleRelease(pending)
        }
      }, 5000)
    }
    SJLog.d(`onDestroyToFlutter(${pageId})`, null, TAG, TAG1)
    const event: Map<Object, Object> = new Map()
    event.set('pageId', pageId)
    this.sendEventToFlutter('onDestroy', event)
    return engine !== null && pageId.length > 0
  }

  public onHostDetached(pageId: string, engine: FlutterEngine): void {
    if (SJFlutterEngineManager.isSharedEngine(engine) &&
      (this.retainedSharedPages.has(pageId) || SJPageManager.getPage(pageId) !== null)) {
      return
    }
    const pending = this.pendingDestroy.get(pageId)
    if (pending && pending.engine === engine) {
      pending.hostDetached = true
      if (pending.confirmed) {
        this.scheduleRelease(pending)
      }
    }
  }

  private acknowledgeDestroy(call: MethodCall, result: MethodResult): void {
    const pageId = SJMethodParser.getString(call, 'pageId') ?? ''
    const pending = this.pendingDestroy.get(pageId)
    const accepted =
      pending !== undefined && !pending.engineDestroying && SJPageManager.engine(pageId) === pending.engine &&
        pending.engine.getPlugins()?.get(this.getUniqueClassName()) === this
    result.success(accepted)
    if (accepted && pending) {
      pending.confirmed = true
      this.scheduleRelease(pending)
    }
  }

  private scheduleRelease(pending: SJPendingDestroy): void {
    if (pending.releaseTask >= 0) {
      return
    }
    const delay = pending.engineDestroying || !pending.destroyEngine || SJFlutterEngineManager.isSharedEngine(pending.engine)
      ? 0
      : INDEPENDENT_ENGINE_RELEASE_DELAY
    pending.releaseTask = setTimeout(() => {
      pending.releaseTask = -1
      if (this.pendingDestroy.get(pending.pageId) !== pending) {
        return
      }
      if (pending.engineDestroying) {
        this.removePending(pending)
        SJPageManager.removeEngineForPageId(pending.pageId, pending.engine)
        this.removeCachedEngine(pending)
      } else if (pending.confirmed && pending.hostDetached) {
        this.removePending(pending)
        SJPageManager.removeEngineForPageId(pending.pageId, pending.engine)
        if (pending.destroyEngine && !SJFlutterEngineManager.isSharedEngine(pending.engine) &&
          !SJPageManager.hasEngine(pending.engine)) {
          this.removeCachedEngine(pending)
          pending.engine.destroy()
        }
      }
    }, delay)
  }

  private removePending(pending: SJPendingDestroy): void {
    this.pendingDestroy.delete(pending.pageId)
    if (pending.timeout >= 0) {
      clearTimeout(pending.timeout)
      pending.timeout = -1
    }
    if (pending.releaseTask >= 0) {
      clearTimeout(pending.releaseTask)
      pending.releaseTask = -1
    }
    if (pending.listener) {
      pending.engine.removeEngineLifecycleListener(pending.listener)
      pending.listener = null
    }
  }

  private removeCachedEngine(pending: SJPendingDestroy): void {
    if (pending.engineCacheId !== null &&
      FlutterEngineCache.getInstance().get(pending.engineCacheId) === pending.engine) {
      FlutterEngineCache.getInstance().remove(pending.engineCacheId)
    }
  }

  /**
   * Flutter页面生命周期
   */
  private flutterRouteEvent(call: MethodCall, result: MethodResult): void {
    if (!(call.args instanceof Map)) {
      result.success(false)
      return
    }

    // Flutter 容器
    const hostPageId = SJMethodParser.getString(call, 'hostPageId') ?? ''
    // Push/Pop
    const pageId = SJMethodParser.getString(call, 'pageId') ?? ''
    const pageName = SJMethodParser.getString(call, 'pageName') ?? ''
    const prevPageId = SJMethodParser.getString(call, 'prevPageId') ?? ''
    const prevPageName = SJMethodParser.getString(call, 'prevPageName') ?? ''
    // Replace
    const newPageId = SJMethodParser.getString(call, 'newPageId') ?? ''
    const newPageName = SJMethodParser.getString(call, 'newPageName') ?? ''
    const oldPageId = SJMethodParser.getString(call, 'oldPageId') ?? ''
    const oldPageName = SJMethodParser.getString(call, 'oldPageName') ?? ''

    const target = SJPageManager.getPage(hostPageId)
    const page = target instanceof SJFlutterAbility || target instanceof SJFlutterEntry ? target : null
    const engine = page ? SJPageManager.engine(page.getPageId()) : null
    if (!page || page.getPageRoutePlugin() !== this ||
      !engine || engine.getPlugins()?.get(this.getUniqueClassName()) !== this) {
      result.success(false)
      return
    }

    switch (call.method) {
      case 'FlutterNavigator-didPush':
        page.flutterDidPush(pageId, pageName, prevPageId, prevPageName)
        break
      case 'FlutterNavigator-didPop':
        page.flutterDidPop(pageId, pageName, prevPageId, prevPageName)
        break
      case 'FlutterNavigator-didRemove':
        page.flutterDidRemove(pageId, pageName, prevPageId, prevPageName)
        break
      case 'FlutterNavigator-didReplace':
        page.flutterDidReplace(newPageId, newPageName, oldPageId, oldPageName)
        break
      case 'FlutterNavigator-didStartUserGesture':
        page.flutterDidStartUserGesture(pageId, pageName, prevPageId, prevPageName)
        break
      case 'FlutterNavigator-didStopUserGesture':
        page.flutterDidStopUserGesture()
        break
      default:
        result.success(false)
        return
    }
    SJLog.d(call.method, call.args, TAG, TAG1)
    result.success(true)
  }

  /**
   * 页面显示
   * */
  public onAppearToFlutter(pageId: string, request: SJPageRouteRequest): void {
    SJLog.d(`onAppearToFlutter(${pageId})`, null, TAG, TAG1)
    const event: Map<Object, Object> = new Map()
    event.set('pageId', pageId)
    event.set('pageRouteRequest', request.toMap())
    this.sendEventToFlutter('onAppear', event)
  }

  /**
   * 页面消失
   * */
  public onDisappearToFlutter(pageId: string): void {
    SJLog.d(`onDisappearToFlutter(${pageId})`, null, TAG, TAG1)
    const event: Map<Object, Object> = new Map()
    event.set('pageId', pageId)
    this.sendEventToFlutter('onDisappear', event)
  }

  /**
   * 返回结果
   * */
  public onResultToFlutter(name: string, info: Map<Object, Object>, pageRouteRequest: SJPageRouteRequest): void {
    SJLog.d(`onResultToFlutter(${name})`, info, TAG, TAG1)
    const event: Map<Object, Object> = new Map()
    event.set('pageRouteRequest', pageRouteRequest.toMap())
    event.set('name', name)
    event.set('info', info)
    this.sendEventToFlutter('onResult', event)
  }
}

class SJPageEventSink implements StreamHandler {
  private eventSink: EventSink | null = null
  private eventQueue: Array<string> = []
  private sending: boolean = false
  private closed: boolean = false

  onListen(args: Object, events: EventSink): void {
    if (this.closed) {
      events.endOfStream()
      return
    }
    this.eventSink = events
    this.sendPendingEvents()
  }

  onCancel(args: Object): void {
    this.eventSink = null
    this.eventQueue = []
  }

  /**
   * Send event to Flutter
   */
  sendEventToFlutter(name: string, info: Map<Object, Object>) {
    if (this.closed) {
      return
    }

    // Event
    const event: Map<Object, Object> = new Map()
    event.set('name', name)
    if (info != null) {
      event.set('info', info)
    }
    SJLog.d('SJPageEventSink:: sendEventToFlutter(), event', event, TAG, TAG1)

    // 入队时序列化，避免等待订阅期间继续持有调用方对象或被后续修改。
    const json = SJMapParser.toJson(event)
    if (json.length > 0) {
      this.eventQueue.push(json)
      this.sendPendingEvents()
    }
  }

  close(): void {
    const sink = this.eventSink
    this.closed = true
    this.eventSink = null
    this.eventQueue = []
    sink?.endOfStream()
  }

  private sendPendingEvents(): void {
    if (this.sending || this.closed) {
      return
    }
    this.sending = true
    try {
      while (!this.closed && this.eventSink !== null && this.eventQueue.length > 0) {
        const event = this.eventQueue.shift()
        if (event !== undefined) {
          try {
            this.eventSink.success(event)
          } catch (error) {
            SJLog.e('Failed to send page event', error, TAG, TAG1)
          }
        }
      }
    } finally {
      this.sending = false
    }
  }
}

/** 只保存引擎和本轮状态，不保存Ability/Entry/Context。 */
class SJPendingDestroy {
  pageId: string
  engine: FlutterEngine
  destroyEngine: boolean
  engineCacheId: string | null
  confirmed: boolean = false
  hostDetached: boolean = false
  engineDestroying: boolean = false
  timeout: number = -1
  releaseTask: number = -1
  listener: EngineLifecycleListener | null = null

  constructor(pageId: string, engine: FlutterEngine, destroyEngine: boolean, engineCacheId: string | null) {
    this.pageId = pageId
    this.engine = engine
    this.destroyEngine = destroyEngine
    this.engineCacheId = engineCacheId
  }
}

class SJReleaseListener implements EngineLifecycleListener {
  private pending: SJPendingDestroy
  private release: () => void

  constructor(pending: SJPendingDestroy, release: () => void) {
    this.pending = pending
    this.release = release
  }

  onPreEngineRestart(): void {
  }

  onEngineWillDestroy(): void {
    this.pending.engineDestroying = true
    // SDK正在遍历生命周期监听；清理投递下一轮，禁止在回调内重入destroy。
    this.release()
  }
}
