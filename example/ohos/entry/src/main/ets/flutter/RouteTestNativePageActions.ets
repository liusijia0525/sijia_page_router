import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey';
import { SJBasePage, SJPageManager, SJPageRouteRequest } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager';
import { RouteTestChannel } from './RouteTestChannel';
import { PageRouter } from '../base/router/PageRouter';

export class RouteTestNativePageActions {
    private autoReturnScheduled: boolean = false;
    private openedMixedRoute: boolean = false;
    private pendingReturn: number | undefined;

    cancel(): void {
        if (this.pendingReturn !== undefined) {
            clearTimeout(this.pendingReturn);
            this.pendingReturn = undefined;
        }
    }

    openNextMixedRoute(page: SJBasePage): void {
        if (this.openedMixedRoute || SJPageManager.getTopPage() !== page) {
            return;
        }
        const body = page.getPageRouteRequest()?.getBody();
        const argumentsMap = body ? SJMapParser.getMap(body, 'mixedRouteNext') : undefined;
        if (!argumentsMap) {
            return;
        }
        const request = SJPageRouteRequest.fromMap(argumentsMap);
        if (!request.isFlutter()) {
            return;
        }
        this.openedMixedRoute = true;
        request.fromPageId = page.getPageId();
        PageRouter.openPage(request);
    }

    scheduleNativeReturn(page: SJBasePage): void {
        const request = page.getPageRouteRequest();
        const delay = request?.getInt('autoReturnMillis') ?? 0;
        if (delay <= 0 || this.autoReturnScheduled)
            return;
        this.autoReturnScheduled = true;
        const weak = new WeakRef(page);
        this.pendingReturn = setTimeout(() => {
            this.pendingReturn = undefined;
            const current = weak.deref();
            if (!current)
                return;
            const route = current.getPageRouteRequest();
            if (!route)
                throw new Error('Native route request was lost');
            const count = route.getInt('callbackCount') ?? 1;
            for (let index = 0; index < count; index++) {
                const info = new Map<Object, Object>([['token', route.getString('token') ?? ''], ['value', 42], ['index', index]]);
                const receiver = SJPageManager.getPage(route.fromPageId ?? '') ??
                    SJPageManager.getHostPage(route.fromPageId ?? '');
                if (!receiver)
                    throw new Error(`Native callback receiver missing: ${route.fromPageId}`);
                const observation12: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", current.getPageId()], ["name", 'native-result'], ["info", SJMapParser.toRecord(info)], ["request", route.toRecord()]]));
                RouteTestChannel.shared().nativeEvent('ohos.result.send', observation12);
                receiver.onResult('native-result', info, route);
            }
            current.close(false);
        }, delay);
    }
}
