import { Want } from '@kit.AbilityKit';
import { FlutterManager } from '@ohos/flutter_ohos';
import { SJStringUtils, SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey';
import { SJPageRouteRequest, SJPageManager } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager';
import { SJPageRouteBridge, SJPageRouteBridgeDelegate } from 'sijia_page_router/src/main/ets/components/plugin/SJPageRouteBridge';
import { RouteTestChannel } from '../../flutter/RouteTestChannel';
import { WebWhiteList } from './interceptor/WebWhiteList';
import { PageFactory } from './PageFactory';

export class PageRouter implements SJPageRouteBridgeDelegate {
    private static readonly delegate: PageRouter = new PageRouter();
    private static interceptors: Array<RouteInterceptor> = [new WebWhiteList()];

    static install(): void {
        SJPageRouteBridge.delegate = PageRouter.delegate;
    }

    openPage(request: SJPageRouteRequest): void {
        PageRouter.openPage(request);
    }
    static open(url: string, body?: Map<Object, Object>): void { PageRouter.openPage(new SJPageRouteRequest(url, body)); }
    static openPage(request: SJPageRouteRequest): void {
        for (const interceptor of PageRouter.interceptors)
            if (interceptor.intercept(request))
                return;
        if (request.getUrlHeadPart() === 'sijia://native/main') {
            SJPageManager.backToPageURL('sijia://flutter/main', false);
            return;
        }
        const target = PageFactory.destination(request);
        if (!target) {
            return;
        }
        const page = SJPageManager.getTopPage();
        if (!page)
            throw new Error('No visible page can open a route');
        if (SJStringUtils.isEmpty(request.fromPageId))
            request.fromPageId = page.getPageId();
        const hostAbility = page.getHostAbility();
        if (!hostAbility)
            throw new Error('Current page has no UIAbility context');
        const context = hostAbility.context;
        const observation1: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["request", request.toRecord()]]));
        RouteTestChannel.shared(context).nativeEvent('ohos.route.open', (observation1));
        if (request.isFlutter() && request.getString('ohosHost') === 'entry') {
            const stage = FlutterManager.getInstance().getWindowStage(hostAbility);
            if (!stage)
                throw new Error('Current page has no window stage');
            stage.getMainWindowSync().getUIContext().getRouter()
                .pushUrl({ url: 'pages/FlutterEntryPage', params: request.toWantParameters() })
                .catch((error: Error) => PageRouter.reportOpenError(request, error));
            return;
        }
        const want: Want = {
            bundleName: context.applicationInfo.name,
            abilityName: target.ability,
            uri: target.uri,
            parameters: request.toWantParameters()
        };
        context.startAbility(want).catch((error: Error) => PageRouter.reportOpenError(request, error));
    }
    closeForPageURL(pageURL: string, animated: boolean): void {
        this.closeForPageList([pageURL], animated);
    }
    closeForPageList(pageList: string[], animated: boolean): void {
        const root = SJPageManager.getAllPages().find(page => page.getPageRouteRequest()?.getUrlHeadPart() === 'sijia://flutter/main');
        SJPageManager.closeForPageList(pageList, animated, root?.getPageId() ?? '');
    }
    backToPageURL(pageURL: string, animated: boolean): void {
        SJPageManager.backToPageURL(pageURL, animated);
    }
    findForPageURL(pageURL: string): string {
        return SJPageManager.findForPageURL(pageURL)?.getPageId() ?? '';
    }
    private static reportOpenError(request: SJPageRouteRequest, error: Error): void {
        const fields: Map<Object, Object> = new Map<Object, Object>();
        fields.set('url', request.getUrl());
        fields.set('error', String(error));
        RouteTestChannel.shared().nativeEvent('ohos.route.error', SJMapParser.toRecord(fields));
    }
    static sendPageRouteRespond(request: SJPageRouteRequest, name: string, info: Map<Object, Object>): void {
        const sourceId = request.fromPageId ?? '';
        (SJPageManager.getPage(sourceId) ?? SJPageManager.getHostPage(sourceId))?.onResult(name, info, request);
    }
    static addInterceptor(interceptor: RouteInterceptor): void {
        if (!PageRouter.interceptors.includes(interceptor))
            PageRouter.interceptors.push(interceptor);
    }
}
export interface RouteInterceptor {
    intercept(request: SJPageRouteRequest): boolean;
}
