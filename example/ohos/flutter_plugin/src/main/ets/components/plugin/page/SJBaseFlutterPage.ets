import { SJBasePage } from './SJBasePage'
import { SJFlutterNavigator } from './SJFlutterNavigator'

/** 接收 Flutter Navigator 事件的页面容器。 */
export interface SJBaseFlutterPage extends SJBasePage {
  getFlutterNavigator(): SJFlutterNavigator | null

  flutterDidPush(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void

  flutterDidPop(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void

  flutterDidRemove(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void

  flutterDidReplace(newPageId: string, newPageName: string, oldPageId: string, oldPageName: string): void

  flutterDidStartUserGesture(pageId: string, pageName: string, prevPageId: string, prevPageName: string): void

  flutterDidStopUserGesture(): void
}
