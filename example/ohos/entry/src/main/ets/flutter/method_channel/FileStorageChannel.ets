import { SJMethodChannel } from 'sijia_invoke/src/main/ets/components/plugin/method_channel/SJMethodChannel'
import { MethodResult } from '@ohos/flutter_ohos'
import { SJFileStorageManager } from 'sijia_base_kit/src/main/ets/components/plugin/file_storage/SJFileStorageManager'
import { WORK_DIR, TEMP_DIR } from 'sijia_base_kit/src/main/ets/components/plugin/file_storage/SJFileStorageModuleConfig'
import { common } from '@kit.AbilityKit'

const TAG = 'MyApp'
const TAG1 = 'FileStorageChannel'

export class FileStorageChannel extends SJMethodChannel {
  private context: common.Context

  constructor(context: common.Context) {
    super('com.sijia.flutter/file_storage_channel')
    this.context = context
  }

  onMethodCall(method: string, args: Map<Object, Object>, result: MethodResult): void {
    if (method === 'getStorageDir') {
      const dir = SJFileStorageManager.getModuleDir(this.context, WORK_DIR)
      result.success(dir)
    } else if (method === 'getTempDir') {
      const dir = SJFileStorageManager.getModuleDir(this.context, TEMP_DIR)
      result.success(dir)
    } else {
      result.notImplemented()
    }
  }
}
