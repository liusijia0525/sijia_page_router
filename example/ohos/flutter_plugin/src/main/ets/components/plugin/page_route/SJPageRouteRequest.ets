import { SJPageRouteLog as SJLog } from '../utils/SJPageRouteLog'
import { SJPageRouteOptions } from './SJPageRouteOptions'
import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJMapParser'
import Url from '@ohos.url'
import { SJStringUtils } from 'sijia_base_kit/src/main/ets/components/utils/SJStringUtils'
import { SJPageManager } from '../SJPageManager'

export { SJPageRouteOptions, OpenStyle } from './SJPageRouteOptions'

const TAG: string = 'PageRouter'

/**
 * Open 信息
 */
export class SJPageRouteRequest {
  /**
   * Open info
   * */
  private readonly mUrl: string
  private readonly mBody: Map<Object, Object>
  private readonly mOptions: SJPageRouteOptions
  /**
   * Open url
   * */
  private mUrlHeadPart: string | null = null
  private mUrlHostPath: string | null = null
  private mUrlQuery: Map<Object, Object> | null = null
  private mAllQuery: Map<Object, Object> | null = null
  /**
   * Open callback
   * */
  public fromPageId: string | null = null
  public fromFuncId: string | null = null
  public onResult?: (name: string, info: Map<Object, Object>) => void

  constructor(url: string, body?: Map<Object, Object>, config?: SJPageRouteOptions) {
    this.mUrl = url
    this.mBody = body || new Map<Object, Object>()
    this.mOptions = config || new SJPageRouteOptions()
  }

  /**
   * Map to SJPageRouteRequest
   * */
  public static fromMap(map: Map<Object, Object>): SJPageRouteRequest {
    const url = SJMapParser.getString(map, 'url') ?? ''
    const body = SJMapParser.getMap(map, 'body') ?? new Map<Object, Object>()
    const config = new SJPageRouteOptions(SJMapParser.getMap(map, 'options'))
    const pageRouteRequest = new SJPageRouteRequest(url, body, config)
    pageRouteRequest.fromPageId = SJMapParser.getString(map, 'fromPageId') ?? null
    pageRouteRequest.fromFuncId = SJMapParser.getString(map, 'fromFuncId') ?? null
    return pageRouteRequest
  }

  /**
   * SJPageRouteRequest to Map
   * */
  public toMap(): Map<Object, Object> {
    const map = new Map<Object, Object>()
    map.set('url', this.mUrl)
    map.set('body', this.mBody)
    map.set('options', this.mOptions.toMap())
    if (this.fromPageId) {
      map.set('fromPageId', this.fromPageId)
    }
    if (this.fromFuncId) {
      map.set('fromFuncId', this.fromFuncId)
    }
    return map
  }

  public toRecord(): Record<string, Object> {
    const record: Record<string, Object> = {}
    record['url'] = this.mUrl
    record['body'] = SJMapParser.toRecord(this.mBody)
    record['options'] = this.mOptions.toRecord()
    if (this.fromPageId && SJStringUtils.isNotEmpty(this.fromPageId)) {
      record['fromPageId'] = this.fromPageId
    }
    if (this.fromFuncId && SJStringUtils.isNotEmpty(this.fromFuncId)) {
      record['fromFuncId'] = this.fromFuncId
    }
    return record
  }

  /**
   * Want 的原生参数转换不保证混合数组的值和位置；完整请求通过字符串传输。
   * SJSavedPageState.request 同时支持此键和旧版 url/body/options 参数。
   */
  public toWantParameters(): Record<string, Object> {
    const parameters: Record<string, Object> = {}
    parameters['sijia_page_router.pageRouteRequest'] = JSON.stringify(this.toRecord())
    return parameters
  }

  public getUrl(): string {
    return this.mUrl
  }

  public getBody(): Map<Object, Object> | null {
    return this.mBody
  }

  public getConfig(): SJPageRouteOptions {
    return this.mOptions
  }

  public getUrlHeadPart(): string {
    if (this.mUrlHeadPart === null) {
      this.mUrlHeadPart = this.mUrl.split('?')[0]
    }
    return this.mUrlHeadPart
  }

  public getUrlHostPath(): string | null {
    if (this.mUrlHostPath === null) {
      try {
        const urlObj = Url.URL.parseURL(this.mUrl)
        this.mUrlHostPath = urlObj.host + urlObj.pathname
      } catch (error) {
        SJLog.e('Exception in getUrlHostPath:', String(error), TAG)
      }
    }
    return this.mUrlHostPath
  }

  public getUrlQuery(): Map<Object, Object> {
    if (this.mUrlQuery === null) {
      this.mUrlQuery = new Map<Object, Object>()
      try {
        const urlObj = Url.URL.parseURL(this.mUrl)
        urlObj.params.forEach((value, key) => {
          this.mUrlQuery!.set(key, value)
        })
      } catch (error) {
        SJLog.e('Exception in getUrlQuery:', String(error), TAG)
      }
    }
    return this.mUrlQuery
  }

  public getAllQuery(): Map<Object, Object> {
    if (this.mAllQuery === null) {
      this.mAllQuery = new Map<Object, Object>(this.getUrlQuery())
      if (this.mBody) {
        this.mBody.forEach((value, key) => {
          this.mAllQuery!.set(key, value)
        })
      }
    }
    return this.mAllQuery
  }

  public getObject(key: string): Object | null {
    return this.getAllQuery().get(key) ?? null
  }

  public getString(key: string): string | null {
    return SJMapParser.getString(this.getAllQuery(), key)
  }

  public getBool(key: string): boolean | null {
    return SJMapParser.getBoolean(this.getAllQuery(), key)
  }

  public getInt(key: string): number | null {
    return SJMapParser.getInt(this.getAllQuery(), key)
  }

  public getFloat(key: string): number | null {
    return SJMapParser.getFloat(this.getAllQuery(), key)
  }

  public isFlutter(): boolean {
    const url = this.getUrlHeadPart()
    return url.startsWith(SJPageManager.scheme + '://flutter/')
  }

  public isNative(): boolean {
    const url = this.getUrlHeadPart()
    return url.startsWith(SJPageManager.scheme + '://native/')
  }

  public isWeb(): boolean {
    const url = this.getUrlHeadPart()
    return url.startsWith('http')
  }
}
