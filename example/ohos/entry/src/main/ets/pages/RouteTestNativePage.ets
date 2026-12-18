import { FlutterManager } from '@ohos/flutter_ohos'
import SJNativeAbility, { SJPageRouteRequest } from 'sijia_page_router/src/main/ets/components/plugin/page/SJNativeAbility'
import { PageRouter } from '../base/router/PageRouter'
import { jjPageTypeBadge } from '../components/JJPageTypeBadge'

@Entry
@Component
struct RouteTestNativePage {
  private pushPage(url: string): void {
    const context = this.getUIContext().getHostContext()
    const source = FlutterManager.getInstance().getUIAbility(context) as SJNativeAbility | undefined
    if (!source) {
      return
    }
    const request = new SJPageRouteRequest(url)
    request.fromPageId = source.getPageId()
    PageRouter.openPage(request)
  }

  build() {
    Column() {
      Text('鸿蒙原生路由测试页').fontSize(24).margin({ top: 60 })
      Text('正在验证回调和页面释放').margin({ top: 20 })
      Button('手动 Push Flutter')
        .margin({ top: 20 })
        .onClick(() => this.pushPage('sijia://flutter/test'))
      Button('手动 Push Native')
        .margin({ top: 12 })
        .onClick(() => this.pushPage('sijia://native/test'))
    }.width('100%').height('100%')
      .overlay(jjPageTypeBadge('Native'), { align: Alignment.TopEnd })
  }
}
