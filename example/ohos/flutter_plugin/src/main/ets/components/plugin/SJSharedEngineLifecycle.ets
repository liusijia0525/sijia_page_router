import { EngineLifecycleListener } from '@ohos/flutter_ohos/src/main/ets/embedding/engine/FlutterEngine'

export class SJSharedEngineLifecycle implements EngineLifecycleListener {
  private readonly clear: () => void

  constructor(clear: () => void) {
    this.clear = clear
  }

  onPreEngineRestart(): void {
  }

  onEngineWillDestroy(): void {
    this.clear()
  }
}
