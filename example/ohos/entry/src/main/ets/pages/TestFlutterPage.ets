import { FlutterPage, FlutterManager } from '@ohos/flutter_ohos'
import common from '@ohos.app.ability.common'
import MyFlutterEntryAbility from '../entryability/MyFlutterEntryAbility'
import { RouteTestChannel } from '../flutter/RouteTestChannel'
import { jjPageTypeBadge } from '../components/JJPageTypeBadge'

@Entry(LocalStorage.getShared())
@Component
struct TestFlutterPage {
  @LocalStorageLink('viewId') viewId: string = ''

  private owner(): MyFlutterEntryAbility {
    const context = getContext(this) as common.UIAbilityContext
    return FlutterManager.getInstance().getUIAbility(context) as MyFlutterEntryAbility
  }

  onPageShow(): void {
    const page = this.owner()
    page.onPageShow()
    RouteTestChannel.shared().pageVisibility(page, 'flutter', true)
  }

  onPageHide(): void {
    const page = this.owner()
    RouteTestChannel.shared().pageVisibility(page, 'flutter', false)
    page.onPageHide()
  }

  onBackPress(): boolean { return this.owner().handleBackPress() }

  build() {
    Column() { FlutterPage({ viewId: this.viewId }) }
      .width('100%')
      .height('100%')
      .overlay(jjPageTypeBadge('Flutter'), { align: Alignment.TopEnd })
  }
}
