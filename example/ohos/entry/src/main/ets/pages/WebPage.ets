import { SJLogUtils as SJLog } from 'sijia_base_kit/src/main/ets/components/plugin/log/SJLogUtils'
import { webview } from '@kit.ArkWeb'
import { FlutterManager } from '@ohos/flutter_ohos'
import SJNativeAbility from 'sijia_page_router/src/main/ets/components/plugin/page/SJNativeAbility'
import { WebWhiteList } from '../base/router/interceptor/WebWhiteList'
import { jjPageTypeBadge } from '../components/JJPageTypeBadge'

const TAG: string = 'PageRouter'
const TAG1: string = 'WebPage'

@Entry()
@Component
struct WebPage {
  @State webUrl: string = ''
  @State progress: number = 0
  controller: webview.WebviewController = new webview.WebviewController()

  private allowlist: WebWhiteList = new WebWhiteList()

  private hostAbility(): SJNativeAbility {
    return FlutterManager.getInstance().getUIAbility(this.getUIContext().getHostContext()) as SJNativeAbility
  }

  aboutToAppear(): void {
    const request = this.hostAbility()?.getPageRouteRequest()
    if (request && request.isWeb()) {
      const url = WebWhiteList.routeUrl(request)
      if (!this.allowlist.interceptURL(url)) {
        this.webUrl = url
      }
    }
  }

  build() {
    Column() {
      Column() {
        Button({ type: ButtonType.Normal }) {
          Image($r('sys.media.ohos_ic_compnent_titlebar_back'))
            .backgroundColor(Color.Transparent)
            .borderRadius(20)
            .width(24)
            .height(24)
            .draggable(false)
            .autoResize(false)
            .focusable(true)
            .fillColor($r('sys.color.ohos_id_color_titlebar_icon'))
            .matchTextDirection(true)
        }
        .alignSelf(ItemAlign.Start)
        .backgroundColor($r('sys.color.ohos_id_color_button_normal'))
        .borderRadius(20)
        .width(40)
        .height(40)
        .onClick(() => {
          this.hostAbility()?.close(true)
        })
      }
      .height(56)
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({
        top: 36,
        left: 16
      })

      Progress({ value: this.progress, type: ProgressType.Linear })
        .width('100%')
        .visibility(this.progress <= 99 ? Visibility.Visible : Visibility.None)

      if (this.webUrl) {
        Web({ src: this.webUrl, controller: this.controller })
          .backgroundColor(Color.Transparent)
          .margin({ bottom: 60 })
          .onProgressChange((event) => {
            SJLog.i(`onProgressChange: ${event ? event.newProgress : -1}`, null, TAG, TAG1)
            this.progress = event ? event.newProgress : 0
          })
          .darkMode(WebDarkMode.Auto)
          .forceDarkAccess(true)
          .onLoadIntercept((event) => {
            return this.allowlist.interceptURL(event?.data.getRequestUrl() ?? '')
          })
          .onErrorReceive((event) => {
            if (event) {
              SJLog.e(`onErrorReceive,errorInfo: ${event?.error?.getErrorInfo()}`, null, TAG, TAG1)
            }
          })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 12, right: 12, bottom: 60 })
    .width('100%')
    .height('100%')
    .overlay(jjPageTypeBadge('Native'), { align: Alignment.TopEnd })
  }
}
