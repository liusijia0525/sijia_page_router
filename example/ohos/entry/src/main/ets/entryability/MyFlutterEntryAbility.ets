import { FlutterEngine } from '@ohos/flutter_ohos'
import AbilityConstant from '@ohos.app.ability.AbilityConstant'
import Want from '@ohos.app.ability.Want'
import SJFlutterAbility from 'sijia_page_router/src/main/ets/components/plugin/page/SJFlutterAbility'
import { FlutterEngineManager } from '../flutter/FlutterEngineManager'
import { FlutterPluginSetup } from '../flutter/FlutterPluginSetup'
import { RouteTestChannel } from '../flutter/RouteTestChannel'

export default class MyFlutterEntryAbility extends SJFlutterAbility {
  getCachedEngineGroupId(): string | null {
    return super.getCachedEngineGroupId() ??
      FlutterEngineManager.engineGroupId(this.context, this.getFlutterShellArgs().toArray() ?? [])
  }

  configureFlutterEngine(engine: FlutterEngine): void {
    super.configureFlutterEngine(engine)
    FlutterEngineManager.configureEngine(engine)
  }

  pagePath(): string { return 'pages/TestFlutterPage' }

  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    FlutterPluginSetup.setup(this.context.getApplicationContext())
    await super.onCreate(want, launchParam)
    RouteTestChannel.shared().lifecycle(this, 'flutter', 'create')
  }

  onDestroy(): void {
    RouteTestChannel.shared().lifecycle(this, 'flutter', 'destroy')
    super.onDestroy()
  }

  onForeground(): void {
    super.onForeground()
    RouteTestChannel.shared().abilityVisibility(this, 'flutter', true)
  }

  onBackground(): void {
    RouteTestChannel.shared().abilityVisibility(this, 'flutter', false)
    super.onBackground()
  }
}
