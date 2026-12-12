import { common } from '@kit.AbilityKit'
import { FlutterEngine } from '@ohos/flutter_ohos'
import { SJFlutterEngineManager } from 'sijia_page_router/src/main/ets/components/plugin/SJFlutterEngineManager'
import { GeneratedPluginRegistrant } from '../plugins/GeneratedPluginRegistrant'

export class FlutterEngineManager {
  static engineGroupId(context: common.Context, shellArgs: string[]): string {
    return SJFlutterEngineManager.prepareEngineGroup(context, shellArgs)
  }

  static configureEngine(engine: FlutterEngine): void {
    GeneratedPluginRegistrant.registerWith(engine)
  }
}
