/*
* Copyright (c) 2023 Hunan OpenValley Digital Industry Development Co., Ltd.
* Licensed under the Apache License, Version 2.0 (the License).
* you may not use this file except in compliance with the License.
* You may obtain a copy of the License at
*
*     http://www.apache.org/licenses/LICENSE-2.0
*
* Unless required by applicable law or agreed to in writing, software
* distributed under the License is distributed on an AS IS BASIS,
* WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
* See the License for the specific language governing permissions and
* limitations under the License.
*/

import { SJLogUtils as SJLog } from 'sijia_base_kit/src/main/ets/components/plugin/log/SJLogUtils'
import common from '@ohos.app.ability.common'
import { router } from '@kit.ArkUI'
import { PageRouter } from '../base/router/PageRouter'
import { SJPageRouteRequest } from 'sijia_page_router/src/main/ets/components/plugin/page_route/SJPageRouteRequest'
import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJMapParser'
import { jjPageTypeBadge } from '../components/JJPageTypeBadge'

const TAG: string = 'PageRouter'
const TAG1: string = 'MyApp'
const TAG2: string = 'IndexPage'

@Entry(LocalStorage.getShared())
@Component
struct IndexPage {
  private context = getContext(this) as common.UIAbilityContext

  aboutToAppear(): void {
    const params = router.getParams()
    if (params) {
      SJLog.d('aboutToAppear(), typeof(params)=' + (typeof params), null, TAG, TAG1, TAG2)
      SJLog.d('aboutToAppear()', JSON.stringify(params), TAG, TAG1, TAG2)
    }

    const record: Record<string, Object> = { 'abc': 123 }
    SJLog.d('record', record, TAG, TAG1, TAG2)
  }

  aboutToDisappear(): void {
    SJLog.d('aboutToDisappear()', null, TAG, TAG1, TAG2)
  }

  onPageShow(): void {
    SJLog.d('onPageShow()', null, TAG, TAG1, TAG2)
  }

  onPageHide(): void {
    SJLog.d('onPageHide()', null, TAG, TAG1, TAG2)
  }

  onBackPress(): boolean {
    return false
  }

  build() {
    Column() {

      Text('Index')
        .fontSize(24)
        .fontWeight(500)
        .margin({ top: 46 })

      Button('open(sijia://native/pages/NativeTest01)')
        .width('100%')
        .height(50)
        .margin({ top: 16 })
        .onClick(() => {
          PageRouter.open('sijia://native/pages/NativeTest01')
        })

      Button('open(sijia://flutter/test_01)')
        .width('100%')
        .height(50)
        .margin({ top: 16 })
        .onClick(() => {
          PageRouter.open('sijia://flutter/test_01')
        })

      Button('sendPageRouteRespond()')
        .width('100%')
        .height(50)
        .margin({ top: 16 })
        .onClick(() => {
          const pageRouteRequestMap = SJMapParser.toMap(router.getParams() as Record<string, Object>)
          SJLog.d('pageRouteRequestMap', pageRouteRequestMap, TAG, TAG1, TAG2)
          const pageRouteRequest: SJPageRouteRequest = SJPageRouteRequest.fromMap(pageRouteRequestMap)
          const name: string = 'Test01-Callback'
          const info: Map<Object, Object> = new Map()
          info.set('Test01-abc', '123')
          info.set('Test01-bac', '456')
          PageRouter.sendPageRouteRespond(pageRouteRequest, name, info)
        })
    }
    .width('100%')
    .height('100%')
    .overlay(jjPageTypeBadge('Native'), { align: Alignment.TopEnd })
  }
}
