import { common, UIAbility } from '@kit.AbilityKit'
import { FlutterEngine, FlutterView } from '@ohos/flutter_ohos'
import {
  FlutterAbilityAndEntryDelegate
} from '@ohos/flutter_ohos/src/main/ets/embedding/ohos/FlutterAbilityAndEntryDelegate'
import { SJFlutterEngineManager } from './SJFlutterEngineManager'
import { SJNavigationChannel } from './SJNavigationChannel'

/** Host references remain weak even while the engine is retained for the process. */
export interface SJSharedEngineHost {
  getHostAbility(): UIAbility | null

  getFlutterEngine(): FlutterEngine | null

  getFlutterView(): FlutterView | null

  getSharedEngineDelegate(): FlutterAbilityAndEntryDelegate | null
}

export class SJSharedEngineBinding {
  private static current: WeakRef<SJSharedEngineHost> | null = null

  static owner(): SJSharedEngineHost | null {
    return SJSharedEngineBinding.current?.deref() ?? null
  }

  static hasOwner(): boolean {
    return SJSharedEngineBinding.owner() !== null
  }

  static isOwner(host: SJSharedEngineHost): boolean {
    return SJSharedEngineBinding.owner() === host
  }

  /** Called after the embedding attaches the Ability and configures its engine. */
  static didAttach(host: SJSharedEngineHost): void {
    const engine = host.getFlutterEngine()
    const ability = host.getHostAbility()
    if (engine && ability) {
      SJNavigationChannel.attach(engine, ability)
    }
    if (SJFlutterEngineManager.isSharedEngine(engine)) {
      SJSharedEngineBinding.current = new WeakRef(host)
    }
  }

  static attach(host: SJSharedEngineHost, context: common.Context): boolean {
    const engine = host.getFlutterEngine()
    if (!engine || !SJFlutterEngineManager.isSharedEngine(engine)) {
      return false
    }
    const delegate = host.getSharedEngineDelegate()
    if (!delegate) {
      return false
    }
    const previous = SJSharedEngineBinding.owner()
    if (previous !== host) {
      if (previous) {
        SJSharedEngineBinding.detach(previous)
      }
      // Reattach the retained delegate as well as the surface, so AbilityAware
      // plugins and the platform channel target the newly visible host.
      if (!delegate.isAttached) {
        delegate.onAttach(context)
      }
      SJSharedEngineBinding.didAttach(host)
    }
    host.getFlutterView()?.attachToFlutterEngine(engine)
    return true
  }

  static detach(host: SJSharedEngineHost): void {
    if (!SJSharedEngineBinding.isOwner(host)) {
      return
    }
    const engine = host.getFlutterEngine()
    if (engine) {
      SJNavigationChannel.detach(engine)
    }
    const delegate = host.getSharedEngineDelegate()
    try {
      host.getFlutterView()?.setActive(false)
      if (delegate?.isAttached) {
        delegate.onDetach()
      }
    } finally {
      SJSharedEngineBinding.current = null
    }
  }
}
