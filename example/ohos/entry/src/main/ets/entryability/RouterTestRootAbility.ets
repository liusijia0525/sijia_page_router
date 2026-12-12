import AbilityConstant from '@ohos.app.ability.AbilityConstant'
import Want from '@ohos.app.ability.Want'
import MyFlutterEntryAbility from './MyFlutterEntryAbility'
import { RouteTestChannel } from '../flutter/RouteTestChannel'
import { SJPageRouteRequest } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager'
import { SJSavedPageState } from 'sijia_page_router/src/main/ets/components/plugin/page/SJBasePage'
import { SJFlutterEngineManager } from 'sijia_page_router'

/** 独立根 Ability 可接收重跑命令，子页面仍使用 multiton。 */
export default class RouterTestRootAbility extends MyFlutterEntryAbility {
  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    SJFlutterEngineManager.useSharedEngine = want.parameters?.['SJ_ROUTER_ENGINE_MODE'] === 'SharedEngine'
    const parameters = want.parameters as Record<string, Object> | undefined
    if (!SJSavedPageState.request(parameters)) {
      this.setPageRouteRequest(new SJPageRouteRequest('sijia://flutter/main'))
    }
    RouteTestChannel.shared(this.context).configureLaunch(want)
    await super.onCreate(want, launchParam)
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    super.onNewWant(want, launchParam)
    const run = want.parameters?.['sjRouterRunAgain']
    if (run === true || run === 'true') RouteTestChannel.shared().runAgain(this)
  }
}
