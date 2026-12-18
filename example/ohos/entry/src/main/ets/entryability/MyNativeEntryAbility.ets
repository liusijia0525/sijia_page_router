import AbilityConstant from '@ohos.app.ability.AbilityConstant'
import Want from '@ohos.app.ability.Want'
import window from '@ohos.window'
import SJNativeAbility from 'sijia_page_router/src/main/ets/components/plugin/page/SJNativeAbility'
import { FlutterPluginSetup } from '../flutter/FlutterPluginSetup'
import { RouteTestChannel } from '../flutter/RouteTestChannel'
import { RouteTestNativePageActions } from '../flutter/RouteTestNativePageActions'

export default class MyNativeEntryAbility extends SJNativeAbility {
  private contentPath: string = 'pages/IndexPage'
  private testActions: RouteTestNativePageActions = new RouteTestNativePageActions()

  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    await super.onCreate(want, launchParam)
    FlutterPluginSetup.setup(this.context.getApplicationContext())
    RouteTestChannel.shared(this.context).lifecycle(this, 'native', 'create')
    if (this.getPageRouteRequest()?.isWeb()) this.contentPath = 'pages/WebPage'
    else if (want.uri === 'pages/NativeTest01' || want.uri === 'pages/NativeTest02') this.contentPath = want.uri
    else if (this.getPageRouteRequest()) this.contentPath = 'pages/RouteTestNativePage'
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    super.onWindowStageCreate(stage)
    stage.loadContent(this.contentPath)
  }

  onDestroy(): void {
    this.testActions.cancel()
    RouteTestChannel.shared().lifecycle(this, 'native', 'destroy')
    super.onDestroy()
  }

  onForeground(): void {
    super.onForeground()
    RouteTestChannel.shared().abilityVisibility(this, 'native', true)
    this.testActions.openNextMixedRoute(this)
    this.testActions.scheduleNativeReturn(this)
  }

  onBackground(): void {
    RouteTestChannel.shared().abilityVisibility(this, 'native', false)
    super.onBackground()
  }
}
