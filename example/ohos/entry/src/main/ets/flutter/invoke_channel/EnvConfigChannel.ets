import {
  SJInvokeChannelRegistrar,
  SJInvokeChannel
} from 'sijia_invoke/src/main/ets/components/plugin/invoke_channel/SJInvokeChannelRegistrar'
import { bundleManager } from '@kit.AbilityKit'
import BuildProfile, { DEBUG } from '@ohos/flutter_ohos/BuildProfile'

const TAG = 'MyApp'
const TAG1 = 'EnvConfigChannel'

export class EnvConfigChannel extends SJInvokeChannel {
  constructor() {
    super('com.sijia.flutter/env_config_channel')
  }

  onMethodCall(method: string, args: Map<Object, Object>): Map<Object, Object> {
    if (method === 'getEnvInfo') {
      let map: Map<Object, Object> = new Map()
      map.set('isDebug', this.isDebug())
      map.set('platformVersion', this.platformVersion())
      map.set('appVersionName', this.appVersionName())
      map.set('appVersionCode', this.appVersionCode())
      map.set('flutterVersion', this.flutterVersion())
      map.set('channel', '')
      map.set('serverEnv', this.serverEnv())
      map.set('appBuildUser', this.appBuildUser())
      map.set('appBuildBranch', this.appBuildBranch())
      map.set('appBuildTime', this.appBuildTime())
      return map
    }
    return SJInvokeChannelRegistrar.onError(-1, method + ' is not implemented.')
  }

  isDebug(): boolean {
    const bundleInfo = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION)
    if (bundleInfo.appInfo.debug) {
      return true
    } else if (BuildProfile.DEBUG) {
      return true
    }
    return false
  }

  platformVersion(): string {
    return BuildProfile.HAR_VERSION
  }

  appVersionName(): string {
    return '1.0.0'
  }

  appVersionCode(): number {
    return 1
  }

  flutterVersion(): string {
    return '1.0.0+1'
  }

  serverEnv(): string {
    return 'prod'
  }

  appBuildUser(): string {
    return ''
  }

  appBuildBranch(): string {
    return ''
  }

  appBuildTime(): string {
    return ''
  }
}
