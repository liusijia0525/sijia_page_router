import { common } from '@kit.AbilityKit'
import { FlutterEngine } from '@ohos/flutter_ohos'
import FlutterEngineGroup, { Options } from '@ohos/flutter_ohos/src/main/ets/embedding/engine/FlutterEngineGroup'
import FlutterEngineGroupCache from '@ohos/flutter_ohos/src/main/ets/embedding/engine/FlutterEngineGroupCache'
import { SJSharedEngineLifecycle } from './SJSharedEngineLifecycle'

const PAGE_ENGINE_GROUP = 'sijia_page_router.page_engines'

export class SJFlutterEngineManager {
  /** 多引擎 */
  private static multipleEngineGroup: FlutterEngineGroup | null = null
  /** 单引擎 */
  private static singleEngine: FlutterEngine | null = null
  /** Configure before creating the first Flutter host, as on iOS. */
  public static useSharedEngine: boolean = false

  /** Starts a new engine. The host registers plugins on each returned engine. */
  static makeEngine(context: common.Context, initialRoute: string = '/'): FlutterEngine {
    const application = context.getApplicationContext()
    const groupId = SJFlutterEngineManager.prepareEngineGroup(application, [])
    const multipleEngineGroup = FlutterEngineGroupCache.instance.get(groupId)
    if (!multipleEngineGroup) {
      throw new Error('Page engine group is unavailable')
    }
    SJFlutterEngineManager.multipleEngineGroup = multipleEngineGroup
    return SJFlutterEngineManager.multipleEngineGroup.createAndRunEngineByOptions(
      new Options(application).setInitialRoute(initialRoute))
  }

  /** Returns the process-wide engine. The host registers its plugins when first acquired. */
  static sharedEngine(context: common.Context, shellArgs: string[] = []): FlutterEngine {
    if (SJFlutterEngineManager.singleEngine) {
      return SJFlutterEngineManager.singleEngine
    }
    const application = context.getApplicationContext()
    const group = new FlutterEngineGroup()
    group.checkLoader(application, shellArgs)
    const engine = group.createAndRunEngineByOptions(new Options(application).setInitialRoute('/'))
    engine.addEngineLifecycleListener(new SJSharedEngineLifecycle(() => {
      if (SJFlutterEngineManager.singleEngine === engine) {
        SJFlutterEngineManager.singleEngine = null
      }
    }))
    SJFlutterEngineManager.singleEngine = engine
    return engine
  }

  /** Identity check must never create an engine. */
  static isSharedEngine(engine: FlutterEngine | null): boolean {
    return engine !== null && engine === SJFlutterEngineManager.singleEngine
  }

  /** Dart must finish route disposal while a native page covers Flutter. */
  static setSharedEngineForeground(foreground: boolean): void {
    const lifecycle = SJFlutterEngineManager.singleEngine?.getLifecycleChannel()
    if (foreground) {
      lifecycle?.aWindowIsFocused()
      lifecycle?.appIsResumed()
    } else {
      lifecycle?.appIsPaused()
    }
  }

  /**
   * Returns the shared group ID for FlutterAbility and FlutterEntry.
   * The embedding starts an independent engine with the host's initial route.
   */
  static prepareEngineGroup(context: common.Context, shellArgs: string[]): string {
    const cache = FlutterEngineGroupCache.instance
    if (!cache.contains(PAGE_ENGINE_GROUP)) {
      const multipleEngineGroup = new FlutterEngineGroup()
      multipleEngineGroup.checkLoader(context.getApplicationContext(), shellArgs)
      cache.put(PAGE_ENGINE_GROUP, multipleEngineGroup)
    }
    return PAGE_ENGINE_GROUP
  }
}
