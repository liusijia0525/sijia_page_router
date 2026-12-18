import {
  SJInvokeChannelRegistrar,
  SJInvokeChannel
} from 'sijia_invoke/src/main/ets/components/plugin/invoke_channel/SJInvokeChannelRegistrar'
import { PlatformInfo } from '../platform_info/PlatformInfo'

export class EnvConfigChannel extends SJInvokeChannel {
  constructor() {
    super('com.sijia.flutter/env_config_channel')
  }

  onMethodCall(method: string, args: Map<Object, Object>): Map<Object, Object> {
    if (method === 'getEnvInfo') {
      return PlatformInfo.getEnvInfo()
    }
    return SJInvokeChannelRegistrar.onError(-1, method + ' is not implemented.')
  }
}
