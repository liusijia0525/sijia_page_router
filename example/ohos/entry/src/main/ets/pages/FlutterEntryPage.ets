import { FlutterPage, FlutterEngine, FlutterEngineConfigurator } from '@ohos/flutter_ohos'
import common from '@ohos.app.ability.common'
import SJFlutterEntry, { SJFlutterEntryCloseHandler } from 'sijia_page_router/src/main/ets/components/plugin/page/SJFlutterEntry'
import { SJSavedPageState } from 'sijia_page_router/src/main/ets/components/plugin/page/SJBasePage'
import { FlutterEngineManager } from '../flutter/FlutterEngineManager'
import { RouteTestChannel } from '../flutter/RouteTestChannel'
import { jjPageTypeBadge } from '../components/JJPageTypeBadge'

class RouteTestFlutterEntry extends SJFlutterEntry {
  getCachedEngineGroupId(): string | null {
    return super.getCachedEngineGroupId() ??
      FlutterEngineManager.engineGroupId(this.context, this.getFlutterShellArgs().toArray() ?? [])
  }
}

class EntryConfigurator implements FlutterEngineConfigurator {
  configureFlutterEngine(engine: FlutterEngine): void {
    FlutterEngineManager.configureEngine(engine)
  }
  cleanUpFlutterEngine(engine: FlutterEngine): void {}
}

class EntryCloseHandler implements SJFlutterEntryCloseHandler {
  private callback: (entry: SJFlutterEntry, animated: boolean) => void
  constructor(callback: (entry: SJFlutterEntry, animated: boolean) => void) { this.callback = callback }
  closeEntry(entry: SJFlutterEntry, animated: boolean): void { this.callback(entry, animated) }
}

/** This child owns the real component/engine lifecycle, including hidden removal. */
@Component
struct FlutterEntryContent {
  parameters: Record<string, Object> = {}
  closeHandler: SJFlutterEntryCloseHandler | null = null
  entryAttached: (entry: SJFlutterEntry) => void = () => {}
  entryDetached: (entry: SJFlutterEntry) => void = () => {}
  @Prop @Watch('visibilityChanged') shown: boolean = false
  private flutterEntry: SJFlutterEntry | null = null
  @State viewId: string = ''

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext
    const entry = new RouteTestFlutterEntry(context, this.parameters)
    this.flutterEntry = entry
    const request = SJSavedPageState.request(this.parameters)
    if (!request) throw new Error('Entry route request is missing')
    entry.setPageRouteRequest(request)
    entry.setHostCloseHandler(this.closeHandler)
    entry.setFlutterEngineConfigurator(new EntryConfigurator())
    this.entryAttached(entry)
    RouteTestChannel.shared(context).track(entry, 'entry')
    await entry.aboutToAppear()
    if (this.flutterEntry !== entry) return
    RouteTestChannel.shared().lifecycle(entry, 'entry', 'create')
    this.viewId = entry.getFlutterView().getId()
    if (this.shown) {
      entry.onPageShow()
      RouteTestChannel.shared().pageVisibility(entry, 'entry', true)
    }
  }

  private visibilityChanged(): void {
    const entry = this.flutterEntry
    if (!entry) return
    if (this.shown) {
      entry.onPageShow()
      RouteTestChannel.shared().pageVisibility(entry, 'entry', true)
    } else {
      RouteTestChannel.shared().pageVisibility(entry, 'entry', false)
      entry.onPageHide()
    }
  }

  aboutToDisappear(): void {
    const page = this.flutterEntry
    this.flutterEntry = null
    this.viewId = ''
    if (page) {
      this.entryDetached(page)
      RouteTestChannel.shared().lifecycle(page, 'entry', 'destroy')
      page.aboutToDisappear()
    }
  }

  build() {
    Column() {
      if (this.viewId.length > 0) { FlutterPage({ viewId: this.viewId }) }
    }.width('100%').height('100%')
  }
}

/**
 * ArkUI router cannot delete a covered route. Remove only its Flutter child now,
 * then skip the empty wrapper when it becomes top. Other Entries stay mounted.
 */
@Entry
@Component
struct FlutterEntryPage {
  private parameters: Record<string, Object> = {}
  private routerIndex: number = 0
  private flutterEntry: SJFlutterEntry | null = null
  private closeHandler: EntryCloseHandler = new EntryCloseHandler((entry: SJFlutterEntry, animated: boolean) => {
    this.closeEntry(entry, animated)
  })
  @State mounted: boolean = true
  @State shown: boolean = false

  aboutToAppear(): void {
    const hostRouter = this.getUIContext().getRouter()
    this.parameters = hostRouter.getParams() as Record<string, Object>
    this.routerIndex = hostRouter.getState().index
  }

  private closeEntry(entry: SJFlutterEntry, animated: boolean): void {
    if (!this.mounted || this.flutterEntry !== entry) return
    const hostRouter = this.getUIContext().getRouter()
    if (this.shown) {
      if (hostRouter.getState().index !== this.routerIndex) throw new Error('Entry router identity is no longer current')
      if (this.routerIndex <= 1) throw new Error('The first router page cannot be closed')
      // Let the real route teardown remove the child; cancelling back keeps it mounted.
      hostRouter.back(this.routerIndex - 1)
    } else {
      this.mounted = false
    }
  }

  onPageShow(): void {
    if (!this.mounted) {
      this.getUIContext().getRouter().back(this.routerIndex - 1)
      return
    }
    this.shown = true
  }

  onPageHide(): void { this.shown = false }
  onBackPress(): boolean { return this.flutterEntry?.handleBackPress() ?? false }

  build() {
    Column() {
      if (this.mounted) {
        FlutterEntryContent({
          parameters: this.parameters,
          shown: this.shown,
          closeHandler: this.closeHandler,
          entryAttached: (entry: SJFlutterEntry) => { this.flutterEntry = entry },
          entryDetached: (entry: SJFlutterEntry) => { if (this.flutterEntry === entry) this.flutterEntry = null }
        })
      }
    }.width('100%').height('100%')
      .overlay(jjPageTypeBadge('Flutter'), { align: Alignment.TopEnd })
  }
}
