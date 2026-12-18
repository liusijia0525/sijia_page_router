import { SJPageRouteRequest } from './page_route/SJPageRouteRequest'

export class SJPageRouteBridge {
  // 桥接代理
  public static delegate: SJPageRouteBridgeDelegate | null = null
}

/**
 * 桥接接口
 */
export interface SJPageRouteBridgeDelegate {
  /**
   * 路由跳转
   *
   * @param pageRouteRequest 跳转信息
   */
  openPage(pageRouteRequest: SJPageRouteRequest): void

  closeForPageURL?(pageURL: string, animated: boolean): void

  closeForPageList?(pageList: string[], animated: boolean): void

  backToPageURL?(pageURL: string, animated: boolean): void

  findForPageURL?(pageURL: string): string
}
