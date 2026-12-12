import { SJLogUtils } from 'sijia_base_kit/src/main/ets/components/plugin/log/SJLogUtils'
import { SJPageManager } from '../SJPageManager'

type SJPageRouteLogExtra = null | undefined | string | Map<Object, Object> | Record<string, Object>

/**
 * Page Router log adapter.
 *
 * Debug messages follow SJPageManager.printDebugLog. Info and error messages
 * are always forwarded to the base kit logger.
 */
export class SJPageRouteLog {
  private static isDebugLogEnabled(): boolean {
    return SJPageManager.printDebugLog
  }

  public static d(
    msg: string,
    extra: SJPageRouteLogExtra,
    tag: string,
    tag1: string = '',
    tag2: string = '',
    tag3: string = ''
  ): void {
    if (SJPageRouteLog.isDebugLogEnabled()) {
      SJLogUtils.d(msg, extra, tag, tag1, tag2, tag3)
    }
  }

  public static i(
    msg: string,
    extra: SJPageRouteLogExtra,
    tag: string,
    tag1: string = '',
    tag2: string = '',
    tag3: string = ''
  ): void {
    SJLogUtils.i(msg, extra, tag, tag1, tag2, tag3)
  }

  public static e(
    msg: string,
    extra: SJPageRouteLogExtra,
    tag: string,
    tag1: string = '',
    tag2: string = '',
    tag3: string = ''
  ): void {
    SJLogUtils.e(msg, extra, tag, tag1, tag2, tag3)
  }
}
