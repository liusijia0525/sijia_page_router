import { FlutterEngine, FlutterView } from '@ohos/flutter_ohos'

class SJFlutterRoute {
  readonly pageId: string
  readonly pageName: string

  constructor(pageId: string, pageName: string) {
    this.pageId = pageId
    this.pageName = pageName
  }
}

/** 记录 Flutter 引擎内的 Navigator 路由栈 */
export class SJFlutterNavigator {
  // Flutter Navigator 路由栈
  private routes: SJFlutterRoute[] = []

  push(pageId: string, pageName: string): void {
    this.routes.push(new SJFlutterRoute(pageId, pageName))
  }

  pop(pageId: string, pageName: string): void {
    const top = this.routes.length - 1
    if (top >= 0 && this.matches(this.routes[top], pageId, pageName)) {
      this.routes.splice(top, 1)
    }
  }

  remove(pageId: string, pageName: string, prevPageId?: string, prevPageName?: string): void {
    let matched = -1
    for (let index = this.routes.length - 1; index >= 0; index--) {
      const route = this.routes[index]
      if (!this.matches(route, pageId, pageName)) {
        continue
      }
      if (matched < 0) {
        matched = index
      }
      if (prevPageId === undefined && prevPageName === undefined) {
        break
      }
      const previousMatches = index === 0
        ? prevPageId === '' && prevPageName === ''
        : this.matches(this.routes[index - 1], prevPageId ?? '', prevPageName ?? '')
      if (previousMatches) {
        matched = index
        break
      }
    }
    if (matched >= 0) {
      this.routes.splice(matched, 1)
    }
  }

  replace(newPageId: string, newPageName: string, oldPageId: string, oldPageName: string): void {
    const index = this.findFlutterRoute(oldPageId, oldPageName)
    if (index >= 0) {
      this.routes[index] = new SJFlutterRoute(newPageId, newPageName)
    }
  }

  // Flutter Navigator 路由名称快照，按栈底到栈顶排序。
  getFlutterRouteList(): string[] {
    return this.routes.map((route: SJFlutterRoute) => route.pageName).slice()
  }

  // 是否包含指定的页面
  containsFlutterPage(pageId: string): boolean {
    return this.routes.some((route: SJFlutterRoute) => route.pageId === pageId)
  }

  /** Let Flutter pop internal routes before the system closes the native host. */
  handleBackPress(engine: FlutterEngine, view: FlutterView | null): boolean {
    if ((view?.getKeyboardHeight() ?? 0) > 0) {
      engine.getTextInputChannel()?.textInputMethodHandler?.hide()
      return true
    }
    if (this.routes.length <= 1) {
      return false
    }
    engine.getNavigationChannel()?.popRoute()
    return true
  }

  // 按 pageId 和 pageName 查找。
  private findFlutterRoute(pageId: string, pageName: string): number {
    for (let index = this.routes.length - 1; index >= 0; index--) {
      const route = this.routes[index]
      if (route.pageId === pageId && route.pageName === pageName) {
        return index
      }
    }
    return -1
  }

  // 匹配判断
  private matches(route: SJFlutterRoute, pageId: string, pageName: string): boolean {
    return route.pageId === pageId && route.pageName === pageName
  }
}
