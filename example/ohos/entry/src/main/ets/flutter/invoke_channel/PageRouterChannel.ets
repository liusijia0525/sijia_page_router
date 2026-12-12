import { common } from '@kit.AbilityKit'
import {
  SJInvokeChannelRegistrar,
  SJInvokeChannel
} from 'sijia_invoke/src/main/ets/components/plugin/invoke_channel/SJInvokeChannelRegistrar'
import { SJPageManager } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager'
import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJMapParser'

const TAG = 'MyApp'
const TAG1 = 'PageRouterChannel'

export class PageRouterChannel extends SJInvokeChannel {
  private context: common.Context

  constructor(context: common.Context) {
    super('PageRouterChannel')
    this.context = context
  }

  onMethodCall(method: string, args: Map<Object, Object>): Map<Object, Object> {
    if (method === 'getPageRouteRequest') {
      const pageId = SJMapParser.getString(args, 'pageId') ?? ''
      const page = SJPageManager.getPage(pageId)
      if (page) {
        const pageRouteRequest = page.getPageRouteRequest()
        if (pageRouteRequest) {
          return pageRouteRequest.toMap()
        }
        return SJInvokeChannelRegistrar.onError(-3, 'pageRouteRequest is null')
      }
      return SJInvokeChannelRegistrar.onError(-2, 'page is null')
    }
    return SJInvokeChannelRegistrar.onError(-1, method + ' is not implemented.')
  }
}
