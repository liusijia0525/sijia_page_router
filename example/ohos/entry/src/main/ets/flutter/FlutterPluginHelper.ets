import {
  SJNetworkUtils,
} from 'sijia_base_kit/src/main/ets/components/plugin/network/SJNetworkUtils'
import {
  SJNotificationUtils,
} from 'sijia_base_kit/src/main/ets/components/plugin/notification/SJNotificationUtils'

export class FlutterPluginHelper {
  /** 网络发生变化 (0:异常, 1:未知, 2:WiFi, 3:蜂窝) **/
  static onNetworkChanged(isAvailable: boolean, networkState: number): void {
    SJNetworkUtils.onNetworkChanged(isAvailable, networkState)
  }

  /** 向 Flutter 发生通知 **/
  static sendNotification(name: string, info: Map<Object, Object>): void {
    SJNotificationUtils.sendNotificationToFlutter(name, info)
  }
}