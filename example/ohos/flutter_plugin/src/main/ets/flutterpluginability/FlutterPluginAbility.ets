import { SJLogUtils as SJLog } from 'sijia_base_kit/src/main/ets/components/plugin/log/SJLogUtils'
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'

const TAG: string = 'PageRouter'
const TAG1: string = 'testTag'

export default class FlutterPluginAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    SJLog.i('Ability onCreate', null, TAG, TAG1)
  }

  onDestroy(): void {
    SJLog.i('Ability onDestroy', null, TAG, TAG1)
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    SJLog.i('Ability onWindowStageCreate', null, TAG, TAG1)

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        SJLog.e('Failed to load the content. Cause: ' + String(JSON.stringify(err) ?? ''), null, TAG, TAG1)
        return
      }
      SJLog.i('Succeeded in loading the content.', null, TAG, TAG1)
    })
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    SJLog.i('Ability onWindowStageDestroy', null, TAG, TAG1)
  }

  onForeground(): void {
    // Ability has brought to foreground
    SJLog.i('Ability onForeground', null, TAG, TAG1)
  }

  onBackground(): void {
    // Ability has back to background
    SJLog.i('Ability onBackground', null, TAG, TAG1)
  }
}
