import { SJPageRouteLog as SJLog } from '../utils/SJPageRouteLog'
import AbilityConstant from '@ohos.app.ability.AbilityConstant'
import { FlutterAbility, FlutterEngine, FlutterManager } from '@ohos/flutter_ohos'
import { SJUniqueKey } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey'
import Want from '@ohos.app.ability.Want'
import window from '@ohos.window'
import { SJBasePage, SJPageRouteRequest, SJSavedPageState } from './SJBasePage'
import { SJPageManager } from '../SJPageManager'
import SJPageRoutePlugin from '../SJPageRoutePlugin'
import { SJFlutterNavigator } from './SJFlutterNavigator'
import { SJBaseFlutterPage } from './SJBaseFlutterPage'
import SJFlutterEntry from './SJFlutterEntry'
import { common } from '@kit.AbilityKit'
import {
  FlutterAbilityAndEntryDelegate
} from '@ohos/flutter_ohos/src/main/ets/embedding/ohos/FlutterAbilityAndEntryDelegate'
import { SJFlutterEngineManager } from '../SJFlutterEngineManager'
import { SJNavigationChannel } from '../SJNavigationChannel'
import { SJSharedEngineBinding } from '../SJSharedEngineBinding'

export { SJBasePage, SJPageRouteRequest } from './SJBasePage'

const TAG: string = 'PageRouter'
const TAG1: string = 'SJFlutterAbility'

// SDK 默认触摸距离。销毁后不再让 FlutterView 的回调捕获 FlutterPage/宿主组件。
function detachedTouchSlop(): number {
  return 5
}

export default class SJFlutterAbility extends FlutterAbility implements SJBaseFlutterPage {
  private timestamp: number = Date.now()
  private pageId: string | null = null
  private pageRouteRequest: SJPageRouteRequest | null = null
  private explicitId: boolean = false
  private explicitRequest: boolean = false
  private registered: boolean = false
  private created: boolean = false
  private destroyed: boolean = false
  private abilityForeground: boolean = false
  private pageShown: boolean = true
  private visible: boolean = false
  private releaseDeferred: boolean = false
  private attachedWindowStage: window.WindowStage | null = null
  private flutterNavigator: SJFlutterNavigator = new SJFlutterNavigator()

  getHostAbility(): FlutterAbility {
    return this
  }

  isHostForeground(): boolean {
    return this.abilityForeground
  }

  getDartEntrypointFunctionName(): string {
    return 'main'
  }

  getInitialRoute(): string {
    return SJFlutterEngineManager.useSharedEngine ? '/' : this.getPageId()
  }

  getCreationTime(): number {
    return this.timestamp
  }

  provideFlutterEngine(context: common.Context): FlutterEngine | null {
    if (SJFlutterEngineManager.useSharedEngine) {
      return SJFlutterEngineManager.sharedEngine(context, this.getFlutterShellArgs().toArray() ?? [])
    }
    return super.provideFlutterEngine(context)
  }

  getSharedEngineDelegate(): FlutterAbilityAndEntryDelegate | null {
    const delegate = this.getExclusiveAppComponent()
    return delegate instanceof FlutterAbilityAndEntryDelegate ? delegate : null
  }

  attachToEngineAutomatically(): boolean {
    return !SJFlutterEngineManager.isSharedEngine(this.getFlutterEngine()) && super.attachToEngineAutomatically()
  }

  shouldRestoreAndSaveState(): boolean {
    return !SJFlutterEngineManager.isSharedEngine(this.getFlutterEngine()) && super.shouldRestoreAndSaveState()
  }

  shouldAttachEngineToAbility(): boolean {
    return (!SJFlutterEngineManager.isSharedEngine(this.getFlutterEngine()) || !this.destroyed ||
      SJSharedEngineBinding.isOwner(this)) && super.shouldAttachEngineToAbility()
  }

  shouldDispatchAppLifecycleState(): boolean {
    return (!SJFlutterEngineManager.isSharedEngine(this.getFlutterEngine()) || SJSharedEngineBinding.isOwner(this)) &&
      super.shouldDispatchAppLifecycleState()
  }

  detachFromFlutterEngine(): void {
    if (SJFlutterEngineManager.isSharedEngine(this.getFlutterEngine())) {
      SJSharedEngineBinding.detach(this)
    } else {
      super.detachFromFlutterEngine()
    }
  }

  resumeSharedEngine(): void {
    if (this.visible && SJSharedEngineBinding.attach(this, this.context)) {
      this.getPageRoutePlugin()?.onAppearToFlutter(this.getPageId(), this.getPageRouteRequest()!)
      super.onForeground()
    }
  }

  getPageRoutePlugin(): SJPageRoutePlugin | null {
    const plugin = this.getFlutterEngine()?.getPlugins()?.get('SJPageRoutePlugin')
    return plugin instanceof SJPageRoutePlugin ? plugin : null
  }

  getFlutterNavigator(): SJFlutterNavigator | null {
    return this.flutterNavigator
  }

  flutterDidPush(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void {
    this.getFlutterNavigator()?.push(pageId, pageName)
  }

  flutterDidPop(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void {
    this.getFlutterNavigator()?.pop(pageId, pageName)
  }

  flutterDidRemove(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void {
    this.getFlutterNavigator()?.remove(pageId, pageName, prevPageId, prevPageName)
  }

  flutterDidReplace(newPageId: string, newPageName: string, oldPageId: string, oldPageName: string): void {
    this.getFlutterNavigator()?.replace(newPageId, newPageName, oldPageId, oldPageName)
  }

  flutterDidStartUserGesture(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void {
  }

  flutterDidStopUserGesture(): void {
  }

  handleBackPress(): boolean {
    const engine = this.getFlutterEngine()
    if (!engine || this.destroyed ||
      (SJFlutterEngineManager.isSharedEngine(engine) && !SJSharedEngineBinding.isOwner(this))) {
      return false
    }
    return this.flutterNavigator.handleBackPress(engine, this.getFlutterView())
  }

  getPageId(): string {
    if (this.pageId == null) {
      this.pageId = SJUniqueKey.uuid()
    }
    return this.pageId
  }

  setPageId(pageId: string): void {
    this.explicitId = true
    this.pageId = pageId
  }

  getPageRouteRequest(): SJPageRouteRequest | null {
    if (this.pageRouteRequest == null) {
      this.pageRouteRequest = new SJPageRouteRequest('sijia://flutter/main')
    }
    return this.pageRouteRequest
  }

  setPageRouteRequest(pageRouteRequest: SJPageRouteRequest): void {
    this.explicitRequest = true
    this.pageRouteRequest = pageRouteRequest
  }

  onResult(name: string, info: Map<Object, Object>, request: SJPageRouteRequest): void {
    this.getPageRoutePlugin()?.onResultToFlutter(name, info, request)
  }

  close(animated: boolean): void {
    this.context.terminateSelf()
  }

  onBackPressed(): boolean {
    // HarmonyOS can retain a background Ability on system back. Router children
    // must be destroyed, while the application root keeps the system policy.
    return SJPageManager.getPage('/') === this ? super.onBackPressed() : false
  }

  private registerPage(): void {
    if (!this.registered) {
      SJPageManager.addPage(this)
      this.registered = true
    }
  }

  configureFlutterEngine(flutterEngine: FlutterEngine) {
    this.registerPage()
    SJPageManager.addEngine(flutterEngine, this.getPageId())
    SJSharedEngineBinding.didAttach(this)
    super.configureFlutterEngine(flutterEngine)
  }

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    const parameters = want.parameters as Record<string, Object> | undefined
    const savedId = SJSavedPageState.pageId(parameters)
    const request = SJSavedPageState.request(parameters)
    if (!this.explicitId && savedId) {
      this.pageId = savedId
    }
    if (!this.explicitRequest && request) {
      this.pageRouteRequest = request
    }
    // The HAR starts Dart and drains pending messages inside super.onCreate.
    this.registerPage()
    super.onCreate(want, launchParam)
    this.notifyCreated()
    this.updateVisibility()
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    const request = SJSavedPageState.request(want.parameters as Record<string, Object> | undefined)
    if (request) {
      this.pageRouteRequest = request
    }
    super.onNewWant(want, launchParam)
  }

  onSaveState(reason: AbilityConstant.StateType, parameters: Record<string, Object>): AbilityConstant.OnSaveResult {
    super.onSaveState(reason, parameters)
    SJSavedPageState.save(this, parameters)
    return AbilityConstant.OnSaveResult.ALL_AGREE
  }

  private notifyCreated(): void {
    const plugin = this.getPageRoutePlugin()
    if (!this.created && !this.destroyed && plugin) {
      this.created = true
      plugin.onCreateToFlutter(this.getPageId(), this.getPageRouteRequest()!)
    }
  }

  private updateVisibility(): void {
    const visible = this.abilityForeground && this.pageShown && !this.destroyed
    if (visible === this.visible) {
      return
    }
    this.visible = visible
    if (visible) {
      SJSharedEngineBinding.attach(this, this.context)
      this.notifyCreated()
      SJPageManager.markTop(this)
      this.getPageRoutePlugin()?.onAppearToFlutter(this.getPageId(), this.getPageRouteRequest()!)
    } else {
      this.getPageRoutePlugin()?.onDisappearToFlutter(this.getPageId())
    }
  }

  onPageShow(): void {
    if (this.destroyed || this.pageShown) {
      return
    }
    this.pageShown = true
    if (this.abilityForeground) {
      SJSharedEngineBinding.attach(this, this.context)
    }
    if (this.abilityForeground) {
      super.onForeground()
    }
    this.updateVisibility()
  }

  onPageHide(): void {
    if (this.destroyed || !this.pageShown) {
      return
    }
    this.pageShown = false
    SJSharedEngineBinding.detach(this)
    super.onBackground()
    this.updateVisibility()
    SJPageManager.syncSharedEngineLifecycle()
  }

  onForeground(): void {
    if (this.destroyed) {
      return
    }
    if (this.pageShown) {
      SJSharedEngineBinding.attach(this, this.context)
    }
    if (this.pageShown) {
      super.onForeground()
    }
    if (!this.abilityForeground) {
      this.abilityForeground = true
      this.notifyCreated()
      this.updateVisibility()
    }
    if (this.visible) {
      SJPageManager.markTop(this)
    }
    for (const page of SJPageManager.getAllPages()) {
      if (page instanceof SJFlutterEntry && page.getHostAbility() === this) {
        page.onHostForeground()
      }
    }
    SJPageManager.syncSharedEngineLifecycle()
  }

  onBackground(): void {
    if (this.destroyed) {
      return
    }
    SJSharedEngineBinding.detach(this)
    super.onBackground()
    if (this.abilityForeground) {
      this.abilityForeground = false
      this.updateVisibility()
    }
    for (const page of SJPageManager.getAllPages()) {
      if (page instanceof SJFlutterEntry && page.getHostAbility() === this) {
        page.onHostBackground()
      }
    }
    SJPageManager.syncSharedEngineLifecycle()
  }

  shouldDestroyEngineWithHost(): boolean {
    return !this.releaseDeferred && !SJFlutterEngineManager.isSharedEngine(this.getFlutterEngine()) &&
      super.shouldDestroyEngineWithHost()
  }

  onDestroy(): void {
    if (this.destroyed) {
      return
    }
    const engine = this.getFlutterEngine()
    const plugin = this.getPageRoutePlugin()
    const destroyEngine = engine != null && this.shouldDestroyEngineWithHost()
    this.destroyed = true
    this.getFlutterView()?.setTouchSlopCallbackValue(detachedTouchSlop)
    for (const page of SJPageManager.getAllPages()) {
      if (page instanceof SJFlutterEntry && page.getHostAbility() === this) {
        page.aboutToDisappear()
      }
    }
    this.updateVisibility()
    if (engine && plugin) {
      this.releaseDeferred = plugin.onDestroyToFlutter(this.getPageId(), engine, destroyEngine,
        this.getCachedEngineId() || null)
    } else if (engine) {
      SJPageManager.removeEngineForPageId(this.getPageId(), engine)
    }
    SJPageManager.removePage(this)
    this.registered = false
    FlutterManager.getInstance().popWindowStage(this)
    try {
      SJSharedEngineBinding.detach(this)
      super.onDestroy()
    } finally {
      this.releaseDeferred = false
      if (engine && plugin) {
        plugin.onHostDetached(this.getPageId(), engine)
      }
      setTimeout(() => SJPageManager.resumeSharedEngine(), 0)
    }
  }

  private clearWindowStageListener(): void {
    const stage = this.attachedWindowStage
    this.attachedWindowStage = null
    if (stage) {
      try {
        stage.off('windowStageEvent', this.windowStageEventCallback)
      } catch (error) {
        SJLog.e('windowStage listener cleanup failed', error, TAG, TAG1)
      }
    }
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    this.clearWindowStageListener()
    this.attachedWindowStage = stage
    super.onWindowStageCreate(stage)
    SJNavigationChannel.windowReady(this.getFlutterEngine())
    if (SJSharedEngineBinding.isOwner(this)) {
      SJSharedEngineBinding.attach(this, this.context)
    }
  }

  onWindowStageRestore(stage: window.WindowStage): void {
    FlutterManager.getInstance().pushWindowStage(this, stage)
    super.onWindowStageRestore(stage)
    SJNavigationChannel.windowReady(this.getFlutterEngine())
  }

  onWindowStageDestroy(): void {
    SJSharedEngineBinding.detach(this)
    this.attachedWindowStage = null
    super.onWindowStageDestroy()
  }

  onWindowStageWillDestroy(stage: window.WindowStage): void {
    SJSharedEngineBinding.detach(this)
    super.onWindowStageWillDestroy(stage)
  }
}
