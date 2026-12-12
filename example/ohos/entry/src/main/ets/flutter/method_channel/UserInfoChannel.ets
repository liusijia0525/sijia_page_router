import { SJMethodChannel } from 'sijia_invoke/src/main/ets/components/plugin/method_channel/SJMethodChannel'
import { MethodResult } from '@ohos/flutter_ohos'
import { common } from '@kit.AbilityKit'
import { bundleManager } from '@kit.AbilityKit'
import BuildProfile, { DEBUG } from '@ohos/flutter_ohos/BuildProfile'

const TAG = 'MyApp'
const TAG1 = 'UserInfoChannel'

export class UserInfoChannel extends SJMethodChannel {
  private context: common.Context

  constructor(context: common.Context) {
    super('UserInfoChannel')
    this.context = context
  }

  onMethodCall(method: string, args: Map<Object, Object>, result: MethodResult): void {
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
      result.success(map)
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
