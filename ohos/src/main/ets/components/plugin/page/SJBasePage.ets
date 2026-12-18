import { SJPageRouteLog as SJLog } from '../utils/SJPageRouteLog'
import { SJPageRouteRequest } from '../page_route/SJPageRouteRequest'
import { UIAbility } from '@kit.AbilityKit'
import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey'

export { SJPageRouteRequest, OpenStyle } from '../page_route/SJPageRouteRequest'

const TAG: string = 'PageRouter'
const TAG1: string = 'SJSavedPageState'

/**
 * 页面接口
 */
export interface SJBasePage {
  getHostAbility(): UIAbility | null

  isHostForeground(): boolean

  /**
   * Creation Time
   */
  getCreationTime(): number

  /**
   * Page pageId
   */
  getPageId(): string

  setPageId(pageId: string): void

  /**
   * Page pageRouteRequest
   */
  getPageRouteRequest(): SJPageRouteRequest | null

  setPageRouteRequest(pageRouteRequest: SJPageRouteRequest): void

  /**
   * Page callback
   */
  onResult(name: string, info: Map<Object, Object>, pageRouteRequest: SJPageRouteRequest): void

  /**
   * Page close
   */
  close(animated: boolean): void
}

/** Router-owned Want state; Flutter retains ownership of framework/plugin keys. */
export class SJSavedPageState {
  private static readonly ID_KEY: string = 'sijia_page_router.pageId'
  private static readonly REQUEST_KEY: string = 'sijia_page_router.pageRouteRequest'

  static pageId(parameters: Record<string, Object> | undefined): string | null {
    const value = parameters?.[SJSavedPageState.ID_KEY]
    if (typeof value === 'string' && value.length > 0) {
      return value
    }
    const savedId = parameters?.['sijia_page_router.uniqueId']
    return typeof savedId === 'string' && savedId.length > 0 ? savedId : null
  }

  static request(parameters: Record<string, Object> | undefined): SJPageRouteRequest | null {
    if (!parameters) {
      return null
    }
    const saved = parameters[SJSavedPageState.REQUEST_KEY]
    if (typeof saved === 'string' && saved.length > 0) {
      try {
        return SJPageRouteRequest.fromMap(SJMapParser.toMap(JSON.parse(saved) as Record<string, Object>))
      } catch (error) {
        SJLog.e('Invalid saved page request', error, TAG, TAG1)
      }
    }
    if (typeof parameters['url'] === 'string' && (parameters['url'] as string).length > 0) {
      return SJPageRouteRequest.fromMap(SJMapParser.toMap(parameters))
    }
    return null
  }

  static save(page: SJBasePage, parameters: Record<string, Object>): void {
    parameters[SJSavedPageState.ID_KEY] = page.getPageId()
    const request = page.getPageRouteRequest()
    if (request) {
      parameters[SJSavedPageState.REQUEST_KEY] = JSON.stringify(request.toRecord())
    }
  }
}
