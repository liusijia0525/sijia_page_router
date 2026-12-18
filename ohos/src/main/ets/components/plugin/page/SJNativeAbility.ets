import AbilityConstant from '@ohos.app.ability.AbilityConstant'
import { SJUniqueKey } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey'
import { UIAbility } from '@kit.AbilityKit'
import { FlutterManager } from '@ohos/flutter_ohos'
import Want from '@ohos.app.ability.Want'
import window from '@ohos.window'
import { SJBasePage, SJPageRouteRequest, SJSavedPageState } from './SJBasePage'
import { SJPageManager } from '../SJPageManager'
import SJFlutterEntry from './SJFlutterEntry'

export { SJBasePage, SJPageRouteRequest } from './SJBasePage'

export default class SJNativeAbility extends UIAbility implements SJBasePage {
  private timestamp: number = Date.now()
  private pageId: string | null = null
  private pageRouteRequest: SJPageRouteRequest | null = null
  private explicitId: boolean = false
  private explicitRequest: boolean = false
  private registered: boolean = false
  private foreground: boolean = false
  private destroyed: boolean = false

  getHostAbility(): UIAbility {
    return this
  }

  isHostForeground(): boolean {
    return this.foreground
  }

  getCreationTime(): number {
    return this.timestamp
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
    return this.pageRouteRequest
  }

  setPageRouteRequest(request: SJPageRouteRequest): void {
    this.explicitRequest = true
    this.pageRouteRequest = request
  }

  onResult(name: string, info: Map<Object, Object>, request: SJPageRouteRequest): void {
  }

  close(animated: boolean): void {
    this.context.terminateSelf()
  }

  onBackPressed(): boolean {
    return SJPageManager.getPage('/') === this ? super.onBackPressed() : false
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
    if (!this.registered) {
      FlutterManager.getInstance().pushUIAbility(this)
      SJPageManager.addPage(this)
      this.registered = true
    }
    super.onCreate(want, launchParam)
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

  onDestroy(): void {
    if (this.destroyed) {
      return
    }
    this.destroyed = true
    for (const page of SJPageManager.getAllPages()) {
      if (page instanceof SJFlutterEntry && page.getHostAbility() === this) {
        page.aboutToDisappear()
      }
    }
    this.foreground = false
    SJPageManager.removePage(this)
    const manager = FlutterManager.getInstance()
    manager.popWindowStage(this)
    if (this.registered) {
      manager.popUIAbility(this)
      this.registered = false
    }
    super.onDestroy()
    SJPageManager.syncSharedEngineLifecycle()
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    FlutterManager.getInstance().pushWindowStage(this, stage)
    super.onWindowStageCreate(stage)
  }

  onWindowStageRestore(stage: window.WindowStage): void {
    FlutterManager.getInstance().pushWindowStage(this, stage)
    super.onWindowStageRestore(stage)
  }

  onWindowStageDestroy(): void {
    FlutterManager.getInstance().popWindowStage(this)
    super.onWindowStageDestroy()
  }

  onForeground(): void {
    if (this.destroyed) {
      return
    }
    this.foreground = true
    super.onForeground()
    SJPageManager.markTop(this)
    for (const page of SJPageManager.getAllPages()) {
      if (page instanceof SJFlutterEntry && page.getHostAbility() === this) {
        page.onHostForeground()
      }
    }
    SJPageManager.resumeSharedEngine()
  }

  onBackground(): void {
    if (this.destroyed) {
      return
    }
    this.foreground = false
    super.onBackground()
    for (const page of SJPageManager.getAllPages()) {
      if (page instanceof SJFlutterEntry && page.getHostAbility() === this) {
        page.onHostBackground()
      }
    }
    SJPageManager.syncSharedEngineLifecycle()
  }
}
