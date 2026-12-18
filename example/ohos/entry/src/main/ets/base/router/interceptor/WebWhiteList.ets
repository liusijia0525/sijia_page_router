import { url } from '@kit.ArkTS'
import { SJPageRouteRequest } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager'
import { RouteInterceptor } from '../PageRouter'

export class WebWhiteList implements RouteInterceptor {
  intercept(request: SJPageRouteRequest): boolean {
    return request.isWeb() && this.interceptURL(WebWhiteList.routeUrl(request))
  }

  static routeUrl(request: SJPageRouteRequest): string {
    return request.getUrlHeadPart() === 'sijia://web' ? request.getString('url') ?? '' : request.getUrl()
  }

  interceptURL(value: string): boolean {
    return !WebWhiteList.allows(value)
  }

  // 白名单（正则）
  private static readonly whiteListPatterns: RegExp[] = [
    /^https?:\/\/(?:[a-z0-9-]+\.)*sijia\.com(?::[0-9]+)?(?=[\/?#]|$)/i
  ]

  static allows(value: string): boolean {
    try {
      const target = url.URL.parseURL(value)
      return target.hostname.length > 0 && WebWhiteList.whiteListPatterns.some(pattern => pattern.test(value))
    } catch (_) {
      return false
    }
  }
}
