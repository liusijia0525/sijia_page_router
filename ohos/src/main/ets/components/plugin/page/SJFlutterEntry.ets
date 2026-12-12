import { FlutterEngine, FlutterEntry, FlutterEngineConfigurator, FlutterManager } from '@ohos/flutter_ohos'
import { UIAbility } from '@kit.AbilityKit'
import { router } from '@kit.ArkUI'
import { SJUniqueKey } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey'
import { SJBasePage, SJPageRouteRequest, SJSavedPageState } from './SJBasePage'
import SJPageRoutePlugin from '../SJPageRoutePlugin'
import { SJFlutterNavigator } from './SJFlutterNavigator'
import { SJBaseFlutterPage } from './SJBaseFlutterPage'
import { SJPageManager } from '../SJPageManager'
import {
  FlutterAbilityAndEntryDelegate
} from '@ohos/flutter_ohos/src/main/ets/embedding/ohos/FlutterAbilityAndEntryDelegate'
import { SJFlutterEngineManager } from '../SJFlutterEngineManager'
import { SJSharedEngineBinding } from '../SJSharedEngineBinding'

export { SJBasePage, SJPageRouteRequest } from './SJBasePage'

// SDK 默认触摸距离。销毁后不再让 FlutterView 的回调捕获 FlutterPage/宿主组件。
function detachedTouchSlop(): number {
  return 5
}

/**
 * A component host closes its own Entry by removing that Entry's component.
 * The host must retain this handler while mounted; Entry keeps only a weak reference.
 * Component aboutToDisappear must still call Entry.aboutToDisappear exactly once.
 */
export interface SJFlutterEntryCloseHandler {
  closeEntry(entry: SJFlutterEntry, animated: boolean): void
}

export default class SJFlutterEntry extends FlutterEntry implements SJBaseFlutterPage {
  private timestamp: number = Date.now()
  private pageId: string | null = null
  private pageRouteRequest: SJPageRouteRequest | null = null
  private explicitId: boolean = false
  private explicitRequest: boolean = false
  private navPathStack: NavPathStack | null = null
  private navDestinationId: string | null = null
  private hostCloseHandler: WeakRef<SJFlutterEntryCloseHandler> | null = null
  private routerState: router.RouterState | null = null
  private registered: boolean = false
  private started: boolean = false
  private created: boolean = false
  private destroyed: boolean = false
  private abilityForeground: boolean = false
  private pageShown: boolean = false
  private visible: boolean = false
  private releaseDeferred: boolean = false
  private flutterNavigator: SJFlutterNavigator = new SJFlutterNavigator()

  constructor(context: Context, state: Record<string, Object> = {}) {
    super(context, state)
    this.restorePageState(state)
  }

  getHostAbility(): UIAbility | null {
    return this.uiAbility ?? null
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

  provideFlutterEngine(context: Context): FlutterEngine | null {
    if (SJFlutterEngineManager.useSharedEngine) {
      return SJFlutterEngineManager.sharedEngine(context, this.getFlutterShellArgs().toArray() ?? [])
    }
    return super.provideFlutterEngine(context)
  }

  getSharedEngineDelegate(): FlutterAbilityAndEntryDelegate | null {
    return this.delegate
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
      super.onPageShow()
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

  setPageRouteRequest(request: SJPageRouteRequest): void {
    this.explicitRequest = true
    this.pageRouteRequest = request
  }

  restorePageState(parameters: Record<string, Object>): void {
    if (this.started || this.hasInit) {
      throw new Error('Restore Entry state before starting its engine')
    }
    const savedId = SJSavedPageState.pageId(parameters)
    const request = SJSavedPageState.request(parameters)
    if (!this.explicitId && savedId) {
      this.pageId = savedId
    }
    if (!this.explicitRequest && request) {
      this.pageRouteRequest = request
    }
  }

  savePageState(): Record<string, Object> {
    const state: Record<string, Object> = {}
    SJSavedPageState.save(this, state)
    return state
  }

  setEngineConfigurator(configurator: FlutterEngineConfigurator): void {
    this.setFlutterEngineConfigurator(configurator)
  }

  onResult(name: string, info: Map<Object, Object>, request: SJPageRouteRequest): void {
    this.getPageRoutePlugin()?.onResultToFlutter(name, info, request)
  }

  /**
   * Required for closing a covered Entry hosted by ArkUI router: router cannot remove
   * a middle page. Remove the target component and skip its empty route when exposed.
   * Do not call aboutToDisappear directly from the handler or rebuild other Entries.
   */
  setHostCloseHandler(handler: SJFlutterEntryCloseHandler | null): void {
    this.hostCloseHandler = handler ? new WeakRef(handler) : null
  }

  close(animated: boolean): void {
    if (this.destroyed || !this.registered || SJPageManager.getPage(this.getPageId()) !== this) {
      return
    }
    this.closeHostPage(animated)
  }

  private closeHostPage(animated: boolean): void {
    if (this.navPathStack) {
      if (this.navDestinationId) {
        if (!this.navPathStack.removeByNavDestinationId(this.navDestinationId)) {
          throw new Error('FlutterEntry NavDestination is no longer in its host stack')
        }
        return
      }
      // Legacy onReady(stack) is safe only with a unique saved Entry ID in path params.
      let target = -1
      for (let index = 0; index < this.navPathStack.size(); index++) {
        const params = this.navPathStack.getParamByIndex(index) as Record<string, Object> | undefined
        if (SJSavedPageState.pageId(params) === this.getPageId()) {
          if (target >= 0) {
            throw new Error('FlutterEntry ID matches multiple NavDestinations')
          }
          target = index
        }
      }
      if (target < 0) {
        throw new Error('Bind the Entry NavDestination ID in onReady before closing it')
      }
      if (target === this.navPathStack.size() - 1) {
        this.navPathStack.pop(animated)
      } else {
        if (this.navPathStack.removeByIndexes([target]) !== 1) {
          throw new Error('FlutterEntry path is no longer in its host stack')
        }
      }
      return
    }
    if (this.hostCloseHandler) {
      const handler = this.hostCloseHandler.deref()
      if (!handler) {
        throw new Error('FlutterEntry host close handler is no longer available')
      }
      handler.closeEntry(this, animated)
      return
    }
    const hostWindow = this.windowStage?.getMainWindowSync()
    if (hostWindow && this.pageShown && this.routerState) {
      const hostRouter = hostWindow.getUIContext().getRouter()
      const current = hostRouter.getState()
      const currentId = SJSavedPageState.pageId(current.params as Record<string, Object>)
      const boundId = SJSavedPageState.pageId(this.routerState.params as Record<string, Object>)
      if (current.index === this.routerState.index && current.name === this.routerState.name &&
        current.path === this.routerState.path && currentId === boundId &&
        (!currentId || currentId === this.getPageId())) {
        if (this.routerState.index <= 1) {
          throw new Error('The first router page cannot be closed')
        }
        // A repeated request has the same destination; a cancelled back does not lock this Entry.
        hostRouter.back(this.routerState.index - 1)
        return
      }
    }
    throw new Error('A covered or unbound FlutterEntry requires a host close handler')
  }

  private registerPage(): void {
    if (!this.registered) {
      SJPageManager.addPage(this)
      this.registered = true
    }
  }

  configureFlutterEngine(engine: FlutterEngine) {
    this.registerPage()
    SJPageManager.addEngine(engine, this.getPageId())
    SJSharedEngineBinding.didAttach(this)
    // Keep the HAR public engineConfigurator callback, including host plugin registration.
    super.configureFlutterEngine(engine)
  }

  async aboutToAppear(): Promise<void> {
    if (this.started) {
      return
    }
    this.destroyed = false
    const manager = FlutterManager.getInstance()
    this.uiAbility = manager.getUIAbility(this.context)
    if (!this.uiAbility) {
      throw new Error('FlutterEntry requires a registered host Ability')
    }
    this.windowStage = manager.getWindowStage(this.uiAbility)
    this.routerState = this.windowStage?.getMainWindowSync().getUIContext().getRouter().getState() ?? null
    this.abilityForeground = true
    for (const page of SJPageManager.getAllPages()) {
      if (page !== this && page.getHostAbility() === this.uiAbility) {
        this.abilityForeground = page.isHostForeground()
        break
      }
    }
    // SDK aboutToAppear is synchronous in the supplied HAR. Register before it starts Dart.
    this.registerPage()
    try {
      super.aboutToAppear()
      this.started = true
      this.notifyCreated()
      this.updateVisibility()
    } catch (error) {
      this.aboutToDisappear()
      throw new Error(String(error))
    }
  }

  private notifyCreated(): void {
    const plugin = this.getPageRoutePlugin()
    if (!this.created && !this.destroyed && plugin) {
      this.created = true
      plugin.onCreateToFlutter(this.getPageId(), this.getPageRouteRequest()!)
    }
  }

  private updateVisibility(): void {
    const visible = this.started && this.abilityForeground && this.pageShown && !this.destroyed
    if (visible === this.visible) {
      return
    }
    this.visible = visible
    if (visible) {
      SJSharedEngineBinding.attach(this, this.context)
      this.notifyCreated()
      super.onPageShow()
      SJPageManager.markTop(this)
      this.getPageRoutePlugin()?.onAppearToFlutter(this.getPageId(), this.getPageRouteRequest()!)
    } else {
      super.onPageHide()
      SJSharedEngineBinding.detach(this)
      this.getPageRoutePlugin()?.onDisappearToFlutter(this.getPageId())
    }
    SJPageManager.syncSharedEngineLifecycle()
  }

  onPageShow(): void {
    this.pageShown = true
    this.updateVisibility()
  }

  onPageHide(): void {
    this.pageShown = false
    this.updateVisibility()
  }

  onHostForeground(): void {
    if (this.destroyed) {
      return
    }
    if (!this.abilityForeground) {
      this.abilityForeground = true
      if (this.started) {
        this.notifyCreated()
      }
      this.updateVisibility()
    }
    if (this.visible) {
      SJPageManager.markTop(this)
    }
  }

  onHostBackground(): void {
    if (this.destroyed || !this.abilityForeground) {
      return
    }
    this.abilityForeground = false
    this.updateVisibility()
  }

  shouldDestroyEngineWithHost(): boolean {
    return !this.releaseDeferred && !SJFlutterEngineManager.isSharedEngine(this.getFlutterEngine()) &&
      super.shouldDestroyEngineWithHost()
  }

  aboutToDisappear(): void {
    if (this.destroyed) {
      return
    }
    const engine = this.getFlutterEngine()
    const plugin = this.getPageRoutePlugin()
    const destroyEngine = engine != null && this.shouldDestroyEngineWithHost()
    this.destroyed = true
    this.updateVisibility()
    this.getFlutterView()?.setTouchSlopCallbackValue(detachedTouchSlop)
    if (engine && plugin) {
      this.releaseDeferred = plugin.onDestroyToFlutter(this.getPageId(), engine, destroyEngine,
        this.getCachedEngineId() || null)
    } else if (engine) {
      SJPageManager.removeEngineForPageId(this.getPageId(), engine)
    }
    SJPageManager.removePage(this)
    this.registered = false
    try {
      SJSharedEngineBinding.detach(this)
      // FlutterEntry.onDetach is unconditional in the HAR. An already detached
      // delegate must not clear the current owner's Ability or platform channels.
      if (this.delegate && !this.delegate.isAttached) {
        this.delegate.release()
        this.delegate = null
      }
      super.aboutToDisappear()
    } finally {
      this.releaseDeferred = false
      this.started = false
      this.created = false
      this.hasInit = false
      this.delegate = null
      this.uiAbility = null
      this.windowStage = null
      this.navPathStack = null
      this.navDestinationId = null
      this.hostCloseHandler = null
      this.routerState = null
      this.pageShown = false
      this.flutterNavigator = new SJFlutterNavigator()
      if (engine && plugin) {
        plugin.onHostDetached(this.getPageId(), engine)
      }
      setTimeout(() => SJPageManager.resumeSharedEngine(), 0)
    }
  }

  onBackPress(): void {
    super.onBackPress()
  }

  /** Pass context.pathStack and context.navDestinationId from NavDestination.onReady. */
  onReady(navPathStack: NavPathStack, navDestinationId: string | null = null): void {
    this.navPathStack = navPathStack
    this.navDestinationId = navDestinationId
  }
}
