import { SJLogUtils as SJLog } from 'sijia_base_kit/src/main/ets/components/plugin/log/SJLogUtils'
import { SJMethodChannel } from 'sijia_invoke/src/main/ets/components/plugin/method_channel/SJMethodChannel'
import { MethodResult } from '@ohos/flutter_ohos'
import { common } from '@kit.AbilityKit'
import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJMapParser'
import { SJPageManager } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager'

const TAG: string = 'PageRouter'
const TAG1: string = 'MyApp'
const TAG2: string = 'PageRouteChannel'


export class PageRouteChannel extends SJMethodChannel {
  private context: common.Context

  constructor(context: common.Context) {
    super('com.sijia.flutter/page_route_channel')
    this.context = context
  }

  onMethodCall(method: string, args: Map<Object, Object>, result: MethodResult): void {
    if (method === 'getPageRouteRequest') {
      const pageId = SJMapParser.getString(args, 'pageId') ?? ''
      const page = SJPageManager.getPage(pageId)
      if (page) {
        const pageRouteRequest = page.getPageRouteRequest()
        if (pageRouteRequest) {
          SJLog.i('getPageRouteRequest(), pageId=' + pageId, pageRouteRequest.toMap(), TAG, TAG1, TAG2)
          result.success(pageRouteRequest.toMap())
          return
        }
        result.success(SJMapParser.toMap({
          'code': -2,
          'error': 'pageRouteRequest is null'
        }))
      } else {
        result.success(SJMapParser.toMap({
          'code': -1,
          'error': 'page is null'
        }))
      }
    } else {
      result.notImplemented()
    }
  }
}
