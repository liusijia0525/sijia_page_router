import { SJPageRouteRequest } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager';

export interface RouteDestination {
    ability: string;
    uri: string;
}

export class PageFactory {
    static destination(request: SJPageRouteRequest): RouteDestination | null {
        if (request.isFlutter()) {
            return { ability: 'MyFlutterEntryAbility', uri: 'pages/TestFlutterPage' };
        }
        if (request.isWeb()) {
            return { ability: 'MyNativeEntryAbility', uri: 'pages/WebPage' };
        }
        if (request.isNative()) {
            const head = request.getUrlHeadPart();
            switch (head) {
                case 'sijia://native/test':
                case 'sijia://native/pages/Test01':
                    return { ability: 'MyNativeEntryAbility', uri: 'pages/RouteTestNativePage' };
                case 'sijia://native/pages/NativeTest01':
                    return { ability: 'MyNativeEntryAbility', uri: 'pages/NativeTest01' };
                case 'sijia://native/pages/NativeTest02':
                    return { ability: 'MyNativeEntryAbility', uri: 'pages/NativeTest02' };
            }
        }
        return null;
    }
}
