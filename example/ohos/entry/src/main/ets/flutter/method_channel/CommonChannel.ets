import { SJMethodChannel } from 'sijia_invoke/src/main/ets/components/plugin/method_channel/SJMethodChannel'
import { MethodResult } from '@ohos/flutter_ohos'
import { common } from '@kit.AbilityKit'

const TAG = 'MyApp'
const TAG1 = 'CommonChannel'

export class CommonChannel extends SJMethodChannel {
  private context: common.Context

  constructor(context: common.Context) {
    super('com.sijia.flutter/common_channel')
    this.context = context
  }

  onMethodCall(method: string, args: Map<Object, Object>, result: MethodResult): void {
    if (method === 'testMethodChannel') {
      let map: Map<Object, Object> = new Map()
      map.set('bbb', '123')
      result.success(map)
    } else if (method === 'testMapMethodChannel') {
      let map: Map<Object, Object> = new Map()
      map.set('bbb', '456')
      result.success(map)
    } else if (method === 'testStringMethodChannel') {
      result.success('bbb, 789')
    } else {
      result.notImplemented()
    }
  }
}
