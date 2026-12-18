/** Native ArkUI badge shared by Flutter and native page containers. */
@Component
export struct JJPageTypeBadge {
  @Prop pageType: string = 'Native'

  build() {
    Text(this.pageType)
      .fontSize(12)
      .fontWeight(FontWeight.Bold)
      .fontColor(Color.White)
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .backgroundColor('#B8000000')
      .borderRadius(6)
      .margin({ top: 8, right: 12 })
      .accessibilityText(`页面类型：${this.pageType}`)
      .hitTestBehavior(HitTestMode.Transparent)
  }
}

@Builder
export function jjPageTypeBadge(pageType: string) {
  JJPageTypeBadge({ pageType: pageType })
    .hitTestBehavior(HitTestMode.Transparent)
}
