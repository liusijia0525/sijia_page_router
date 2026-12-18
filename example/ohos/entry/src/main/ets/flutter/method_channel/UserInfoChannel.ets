import { SJMethodChannel } from 'sijia_invoke/src/main/ets/components/plugin/method_channel/SJMethodChannel'
import { MethodResult } from '@ohos/flutter_ohos'
import { common } from '@kit.AbilityKit'
import { PlatformInfo } from '../platform_info/PlatformInfo'

export class UserInfoChannel extends SJMethodChannel {
  private context: common.Context

  constructor(context: common.Context) {
    super('UserInfoChannel')
    this.context = context
  }

  onMethodCall(method: string, args: Map<Object, Object>, result: MethodResult): void {
    if (method === 'getEnvInfo') {
      result.success(PlatformInfo.getEnvInfo())
    } else if (method === 'getUserInfo') {
      let map: Map<Object, Object> = new Map()
      map.set('bbb', '123')
      result.success(map)
    } else if (method === 'setUserInfo') {
      let map: Map<Object, Object> = new Map()
      map.set('bbb', '456')
      result.success(map)
    } else {
      result.notImplemented()
    }
  }
}
