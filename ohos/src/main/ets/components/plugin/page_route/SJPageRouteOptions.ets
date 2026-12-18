import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJMapParser'
import { SJStringUtils } from 'sijia_base_kit/src/main/ets/components/utils/SJStringUtils'

/**
 * Open 配置
 */
export class SJPageRouteOptions {
  // 页面打开方式，默认：Push
  public openStyle: OpenStyle = OpenStyle.Push
  // 页面背景透明，默认：NO，不透明
  public pageBgClear: boolean = false
  // 页面背景颜色，默认：null
  public pageBgColor: string = ''
  // 黑色状态栏，默认：true
  public darkStatusBar: boolean = true
  // 隐藏状态栏，默认：false
  public hideStatusBar: boolean = false
  // 隐藏底部 TabBar，默认：YES
  public hideBottomBar: boolean = true
  // 页面打开是否有跳转动画，默认：YES
  public hasOpenAnimation: boolean = true

  constructor(map?: Map<Object, Object>) {
    if (map) {
      // 页面打开方式，默认：Push
      this.parseOpenStyle(SJMapParser.getString(map, 'openStyle'))
      // 页面背景透明，默认：NO，不透明
      this.pageBgClear = SJMapParser.getBoolean(map, 'pageBgClear') ?? false
      // 页面背景颜色，默认：null
      this.pageBgColor = SJMapParser.getString(map, 'pageBgColor') ?? ''
      // 黑色状态栏，默认：true
      this.darkStatusBar = SJMapParser.getBoolean(map, 'darkStatusBar') ?? true
      // 隐藏状态栏，默认：false
      this.hideStatusBar = SJMapParser.getBoolean(map, 'hideStatusBar') ?? false
      // 隐藏底部 TabBar，默认：YES
      this.hideBottomBar = SJMapParser.getBoolean(map, 'hideBottomBar') ?? true
      // 页面打开是否有跳转动画，默认：YES
      this.hasOpenAnimation = SJMapParser.getBoolean(map, 'hasOpenAnimation') ?? true
    }
  }

  /**
   * string to OpenStyle
   * */
  private parseOpenStyle(openStyle: string | null): void {
    if (openStyle !== null) {
      if (Object.values(OpenStyle).includes(openStyle as OpenStyle)) {
        this.openStyle = openStyle as OpenStyle
      }
    }
  }

  /**
   * to Map
   * */
  public toMap(): Map<Object, Object> {
    const map = new Map<string, Object>()
    switch (this.openStyle) {
      case OpenStyle.Push:
        map.set('openStyle', 'Push')
        break
      case OpenStyle.Present:
        map.set('openStyle', 'Present')
        break
      case OpenStyle.PresentFullScreen:
        map.set('openStyle', 'PresentFullScreen')
        break
      case OpenStyle.Dialog:
        map.set('openStyle', 'Dialog')
        break
    }
    map.set('pageBgClear', this.pageBgClear)
    if (this.pageBgColor && SJStringUtils.isNotEmpty(this.pageBgColor)) {
      map.set('pageBgColor', this.pageBgColor)
    }
    map.set('darkStatusBar', this.darkStatusBar)
    map.set('hideStatusBar', this.hideStatusBar)
    map.set('hideBottomBar', this.hideBottomBar)
    map.set('hasOpenAnimation', this.hasOpenAnimation)
    return map
  }

  public toRecord(): Record<string, Object> {
    const record: Record<string, Object> = {}
    switch (this.openStyle) {
      case OpenStyle.Push:
        record['openStyle'] = 'Push'
        break
      case OpenStyle.Present:
        record['openStyle'] = 'Present'
        break
      case OpenStyle.PresentFullScreen:
        record['openStyle'] = 'PresentFullScreen'
        break
      case OpenStyle.Dialog:
        record['openStyle'] = 'Dialog'
        break
    }
    record['pageBgClear'] = this.pageBgClear
    if (this.pageBgColor && SJStringUtils.isNotEmpty(this.pageBgColor)) {
      record['pageBgColor'] = this.pageBgColor
    }
    record['darkStatusBar'] = this.darkStatusBar
    record['hideStatusBar'] = this.hideStatusBar
    record['hideBottomBar'] = this.hideBottomBar
    record['hasOpenAnimation'] = this.hasOpenAnimation
    return record
  }
}

/**
 * 页面打开样式枚举
 */
export enum OpenStyle {
  Push = 'Push',
  Present = 'Present',
  PresentFullScreen = 'PresentFullScreen',
  Dialog = 'Dialog'
}
