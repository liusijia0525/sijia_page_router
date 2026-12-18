import { SJPageRouteLog as SJLog } from './utils/SJPageRouteLog'
import SJFlutterAbility from './page/SJFlutterAbility'
import SJPageRoutePlugin from './SJPageRoutePlugin'
import { SJBasePage } from './page/SJBasePage'
import SJFlutterEntry from './page/SJFlutterEntry'
import { SJBaseFlutterPage } from './page/SJBaseFlutterPage'
import { FlutterEngine } from '@ohos/flutter_ohos'
import { SJSharedEngineBinding } from './SJSharedEngineBinding'
import { SJFlutterEngineManager } from './SJFlutterEngineManager'

export { SJBasePage, SJPageRouteRequest, OpenStyle } from './page/SJBasePage'

const TAG: string = 'PageRouter'
const TAG1: string = 'SJPageManager'

export class SJPageManager {
  /** The page list stays weak. Only engines survive until Dart acknowledges destroy. */
  private static list: Array<WeakRef<SJBasePage>> = []
  private static engines: Map<string, FlutterEngine> = new Map()
  /** 是否打印Debug日志 */
  public static printDebugLog: boolean = false
  /** 页面路由判断 */
  public static scheme: string = 'sijia'

  /**
   * 添加页面
   */
  public static addPage(page: SJBasePage): void {
    SJLog.d(`addPage(${page.getPageId()})`, null, TAG, TAG1)
    if (SJPageManager.getAllPages().indexOf(page) < 0) {
      SJPageManager.list.push(new WeakRef<SJBasePage>(page))
    }
  }

  /**
   * 移除页面
   */
  public static removePage(page: SJBasePage): void {
    SJLog.d(`removePage(${page.getPageId()})`, null, TAG, TAG1)
    SJPageManager.list = SJPageManager.list.filter((item) => {
      const ref = item.deref()
      return ref !== undefined && ref !== null && ref !== page
    })
  }

  /**
   * 获取页面：通过唯一ID
   */
  public static getPage(pageId: string): SJBasePage | null {
    SJLog.d(`getPage(${pageId})`, null, TAG, TAG1)
    if (!pageId) {
      return null
    }
    const pages = SJPageManager.getAllPages()
    if (pageId === '/') {
      // markTop 会改变前景顺序，根页面按创建顺序查找。
      let root: SJBasePage | null = null
      for (const page of pages) {
        if (root === null || page.getCreationTime() < root.getCreationTime()) {
          root = page
        }
      }
      return root
    }
    for (let i = pages.length - 1; i >= 0; i--) {
      const page = pages[i]
      if (page.getPageId() === pageId) {
        return page
      }
    }
    return null
  }

  /**
   * 获取所有页面
   */
  public static getAllPages(): Array<SJBasePage> {
    const pages: Array<SJBasePage> = []
    const live: Array<WeakRef<SJBasePage>> = []
    for (const item of SJPageManager.list) {
      const page = item.deref()
      if (page) {
        pages.push(page)
        live.push(item)
      }
    }
    SJPageManager.list = live
    return pages
  }

  /**
   * 获取Top页面
   */
  public static getTopPage(): SJBasePage | null {
    const pages = SJPageManager.getAllPages()
    return pages.length > 0 ? pages[pages.length - 1] : null
  }

  /** 页面真正进入前景时更新顶页顺序；重复登记不会复制实例。 */
  public static markTop(page: SJBasePage): void {
    SJPageManager.removePage(page)
    SJPageManager.list.push(new WeakRef<SJBasePage>(page))
  }

  public static findForPageURL(url: string): SJBasePage | null {
    return SJPageManager.findPageInStack(SJPageManager.getAllPages(), url)
  }

  public static closeForPageList(urls: string[], animated: boolean, rootId: string = ''): void {
    const stack = SJPageManager.getAllPages()
    const targets = new Set<string>()
    for (const url of urls) {
      const target = SJPageManager.findPageInStack(stack, url)
      if (target && target.getPageId() !== rootId) {
        targets.add(target.getPageId())
      }
    }
    for (let index = stack.length - 1; index >= 0; index--) {
      const page = stack[index]
      if (targets.delete(page.getPageId()) && SJPageManager.getPage(page.getPageId()) === page) {
        page.close(animated)
      }
    }
  }

  public static backToPageURL(url: string, animated: boolean): void {
    const head = SJPageManager.urlHead(url)
    if (head.length === 0) {
      return
    }
    const stack = SJPageManager.getAllPages()
    const index = stack.findIndex(page => page.getPageRouteRequest()?.getUrlHeadPart() === head)
    if (index >= 0) {
      for (let above = stack.length - 1; above > index; above--) {
        const page = stack[above]
        if (SJPageManager.getPage(page.getPageId()) === page) {
          page.close(animated)
        }
      }
    }
  }

  private static findPageInStack(stack: SJBasePage[], url: string): SJBasePage | null {
    const head = SJPageManager.urlHead(url)
    if (head.length === 0) {
      return null
    }
    for (let index = stack.length - 1; index >= 0; index--) {
      if (stack[index].getPageRouteRequest()?.getUrlHeadPart() === head) {
        return stack[index]
      }
    }
    return null
  }

  private static urlHead(url: string): string {
    const query = url.indexOf('?')
    return query < 0 ? url : url.substring(0, query)
  }

  /** 按 Flutter 路由 ID 查找原生宿主。 */
  public static getHostPage(pageId: string): SJBasePage | null {
    if (pageId.length === 0) {
      return null
    }
    const page = SJPageManager.getPage(pageId)
    if (page) {
      return page
    }
    for (const candidate of SJPageManager.getAllPages()) {
      if (candidate instanceof SJFlutterAbility || candidate instanceof SJFlutterEntry) {
        if (candidate.getFlutterNavigator()?.containsFlutterPage(pageId)) {
          return candidate
        }
      }
    }
    return null
  }

  /**
   * 获取页面：通过PageRoutePlugin
   */
  public static getFlutterHostPageForPlugin(pageRoutePlugin: SJPageRoutePlugin): SJBaseFlutterPage | null {
    if (!pageRoutePlugin) {
      return null
    }

    const pages = SJPageManager.getAllPages()
    const owner = SJSharedEngineBinding.owner()
    if (owner instanceof SJFlutterAbility || owner instanceof SJFlutterEntry) {
      if (pages.indexOf(owner) >= 0 && owner.getPageRoutePlugin() === pageRoutePlugin) {
        return owner
      }
    }
    for (let i = pages.length - 1; i >= 0; i--) {
      const page = pages[i]
      if (page instanceof SJFlutterAbility || page instanceof SJFlutterEntry) {
        if (page.getPageRoutePlugin() === pageRoutePlugin) {
          return page
        }
      }
    }

    return null
  }

  /**
   * 添加引擎
   */
  public static addEngine(engine: FlutterEngine, pageId: string): void {
    SJPageManager.engines.set(pageId, engine)
  }

  /**
   * 删除引擎
   */
  public static engine(pageId: string): FlutterEngine | null {
    return SJPageManager.engines.get(pageId) ?? null
  }

  public static removeEngineForPageId(pageId: string, engine: FlutterEngine): void {
    if (SJPageManager.engines.get(pageId) === engine) {
      SJPageManager.engines.delete(pageId)
    }
  }

  public static hasEngine(engine: FlutterEngine): boolean {
    for (const retained of SJPageManager.engines.values()) {
      if (retained === engine) {
        return true
      }
    }
    return false
  }

  /** Resume only the top visible host; a native page can still cover Flutter. */
  public static resumeSharedEngine(): void {
    const top = SJPageManager.getTopPage()
    const owner = SJSharedEngineBinding.owner()
    if (top && !(top instanceof SJFlutterAbility) && !(top instanceof SJFlutterEntry) && owner) {
      SJSharedEngineBinding.detach(owner)
    }
    SJPageManager.syncSharedEngineLifecycle()
    if (SJSharedEngineBinding.hasOwner()) {
      return
    }
    if (top instanceof SJFlutterAbility || top instanceof SJFlutterEntry) {
      top.resumeSharedEngine()
    }
  }

  public static syncSharedEngineLifecycle(): void {
    SJFlutterEngineManager.setSharedEngineForeground(SJPageManager.getAllPages().some(page => page.isHostForeground()))
  }
}
