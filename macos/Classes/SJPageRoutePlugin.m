//
//  SJPageRoutePlugin.m
//  sijia_page_router
//
//  Created by Sijia on 2022/09/22.
//

#import "SJPageRoutePlugin.h"
#import "SJPageRouteBridge.h"
#import "SJFlutterViewController.h"
#import "SJPageManager.h"
#import <sijia_base_kit/SJFlutterLifecycle.h>
#import "SJPageRouteLog.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJPageRoutePlugin";

@interface SJPagePendingDestroy : NSObject

@property (nonatomic, weak) FlutterEngine *engine;
@property (nonatomic, assign) BOOL acknowledged;

@end

@implementation SJPagePendingDestroy
@end

@interface SJPageRoutePlugin()

@property (nonatomic, strong) NSMutableDictionary<NSString *, SJPagePendingDestroy *> *pendingDestroyPageIds;
@property (nonatomic, strong) SJFlutterLifecycle *flutterLifecycle;
@property (nonatomic, assign) BOOL engineDetached;

@end

@implementation SJPageRoutePlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJPageRoutePlugin *plugin = [[SJPageRoutePlugin alloc] initWithRegistrar:registrar];
    if (plugin == nil) {
        return;
    }
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
    [registrar publish:plugin];
}

+ (SJPageRoutePlugin *)getPagePlugin:(FlutterEngine *)engine {
    NSObject *published = [engine valuePublishedByPlugin:@"SJPageRoutePlugin"];
    if (published && [published isKindOfClass:[SJPageRoutePlugin class]]) {
        SJPageRoutePlugin *plugin = (SJPageRoutePlugin *)published;
        return plugin;
    }
    return nil;
}

#pragma mark - 实例

- (void)dealloc {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"dealloc:: %@", NSStringFromClass([self class])] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"SijiaPageMethodChannel" eventName:@"SijiaPageEventChannel"];
    if (self) {
        _pendingDestroyPageIds = [NSMutableDictionary new];
        _flutterLifecycle = [[SJFlutterLifecycle alloc] initWithAppBackgroundListener:nil pageLifecycleListener:nil];
        __weak SJPageRoutePlugin *weakSelf = self;
        _flutterLifecycle.engineDetachedListener = ^{
            SJPageRoutePlugin *plugin = weakSelf;
            // 先失效，清理期间的回调不能再入队或重新创建销毁等待。
            plugin.engineDetached = YES;
            [plugin.pendingDestroyPageIds removeAllObjects];
            [plugin.methodChannel setMethodCallHandler:nil];
            [plugin.eventChannel setStreamHandler:nil];
            [plugin onCancelWithArguments:nil];
        };
        [_flutterLifecycle onAttachedToEngine:registrar];
        if (!_flutterLifecycle.isEngineAttached) {
            // 关闭回调重入注册时同 messenger 的绑定会被拒绝，不能发布可调用的新实例。
            _engineDetached = YES;
            [self.methodChannel setMethodCallHandler:nil];
            [self.eventChannel setStreamHandler:nil];
            return nil;
        }
    }
    return self;
}

#pragma mark - <FlutterPlugin> Call Flutter

// 关闭一个Flutter页面
- (void)popForPageId:(NSString *)pageId result:(FlutterResult)result {
    if (self.engineDetached) {
        result(FlutterMethodNotImplemented);
        return;
    }
    [self.methodChannel invokeMethod:@"pop" arguments:@{@"pageId": pageId} result:result];
}

#pragma mark - <FlutterPlugin> On call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if (self.engineDetached) {
        result([FlutterError errorWithCode:@"sijia_page_router_plugin_detached" message:@"The page engine is detached." details:nil]);
        return;
    }
    if ([@"getPlatformVersion" isEqualToString:call.method]) {
        result([@"macOS " stringByAppendingString:[[NSProcessInfo processInfo] operatingSystemVersionString]]);
    } else if ([@"getPageInfo" isEqualToString:call.method]) {
        [self getPageInfo:call result:result];
    } else if ([@"getHostPageInfo" isEqualToString:call.method]) {
        [self getHostPageInfo:call result:result];
    } else if ([@"open" isEqualToString:call.method]) {
        [self open:call result:result];
    } else if ([@"sendPageRouteRespond" isEqualToString:call.method]) {
        [self sendPageRouteRespond:call result:result];
    } else if ([@"close" isEqualToString:call.method]) {
        [self close:call result:result];
    } else if ([@"closeForPageURL" isEqualToString:call.method]) {
        [self closeForPageURL:call result:result];
    } else if ([@"closeForPageList" isEqualToString:call.method]) {
        [self closeForPageList:call result:result];
    } else if ([@"backToPageURL" isEqualToString:call.method]) {
        [self backToPageURL:call result:result];
    } else if ([@"findForPageURL" isEqualToString:call.method]) {
        [self findForPageURL:call result:result];
    } else if ([@"acknowledgeDestroy" isEqualToString:call.method]) {
        [self acknowledgeDestroy:call result:result];
    } else if ([call.method hasPrefix:@"FlutterNavigator-"]) {
        [self flutterRouteEvent:call result:result];
    } else {
        result(FlutterMethodNotImplemented);
    }
}

#pragma mark - 获取页面信息

- (void)getPageInfo:(FlutterMethodCall *)call result:(FlutterResult)result {
    NSString *pageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageId" value:@""];
    SJPageManager *manager = [SJPageManager shared];
    id<SJPage> page = [pageId isEqualToString:@"/"] ? [manager flutterHostPageForPlugin:self] : [manager page:pageId];
    result(page ? @{@"pageId": page.getPageId, @"pageRouteRequest": [page.getPageRouteRequest toMap]} : @{});
}

#pragma mark - 获取宿主页面信息

- (void)getHostPageInfo:(FlutterMethodCall *)call result:(FlutterResult)result {
    NSString *flutterPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageId" value:@""];
    if (flutterPageId.length > 0) {
        for (NSViewController *page in [[SJPageManager shared] getAllPages]) {
            if ([page isKindOfClass:SJFlutterViewController.class]) {
                SJFlutterViewController *controller = (SJFlutterViewController *)page;
                if ([controller containsFlutterPage:flutterPageId]) {
                    result(@{@"pageId": controller.getPageId, @"pageRouteRequest": [controller.getPageRouteRequest toMap]});
                    return;
                }
            }
        }
    }
    result(@{});
}

#pragma mark - 打开页面

- (void)open:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"open: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // Open
    SJPageRouteRequest *pageRouteRequest = [[SJPageRouteRequest alloc] initWithCallArguments:call.arguments];
    
    // 向 bridge 发送结果 open
    id<SJPageRouteBridgeDelegate> bridge = [SJPageRouteBridge shared].delegate;
    if (bridge && [bridge respondsToSelector:@selector(open:)]) {
        [bridge open:pageRouteRequest];
    }
    
    // Result
    result(@(YES));
}

#pragma mark - 返回数据

- (void)sendPageRouteRespond:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"sendPageRouteRespond: = %@", call.arguments] extra:nil tag:TAG];
    
    // pageRouteRequest
    NSDictionary *pageRouteRequestDict = [SJArgumentParser getDictionaryFromArgs:call.arguments key:@"pageRouteRequest"];
    SJPageRouteRequest *pageRouteRequest = [[SJPageRouteRequest alloc] initWithCallArguments:pageRouteRequestDict];
    
    // name & info
    NSString *name = [SJArgumentParser getStringFromArgs:call.arguments key:@"name" value:@""];
    NSDictionary *info = [SJArgumentParser getDictionaryFromArgs:call.arguments key:@"info"];
    
    // 向 page 发送 onResult
    id<SJPage> page = [[SJPageManager shared] hostPage:pageRouteRequest.fromPageId];
    if (page && [page respondsToSelector:@selector(onResultWithName:info:pageRouteRequest:)]) {
        if (name && name.length > 0) {
            [page onResultWithName:name info:info pageRouteRequest:pageRouteRequest];
            result(@(YES));
            return;
        }
    }
    
    // Result
    result(@(NO));
}

#pragma mark - 关闭当前页面

- (void)close:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"close: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // arguments
    NSString *pageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageId" value:@""];
    BOOL animated = [SJArgumentParser getBooleanFromArgs:call.arguments key:@"animated" value:YES];
    
    // 向 page 发送 close，关闭当前页面
    id<SJPage> page = [[SJPageManager shared] page:pageId];
    if (page && [page respondsToSelector:@selector(close:)]) {
        [page close:animated];
    }
    
    // Result
    result(@(YES));
}

#pragma mark - 关闭指定页面

- (void)closeForPageURL:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"closeForPageURL: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // arguments
    NSString *pageURL = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageURL" value:@""];
    BOOL animated = [SJArgumentParser getBooleanFromArgs:call.arguments key:@"animated" value:YES];
    
    // 向 bridge 发送 close，关闭指定页面
    id<SJPageRouteBridgeDelegate> bridge = [SJPageRouteBridge shared].delegate;
    if (bridge && [bridge respondsToSelector:@selector(closeForPageURL:animated:)]) {
        [bridge closeForPageURL:pageURL animated:animated];
    }
    
    // Result
    result(@(YES));
}

#pragma mark - 关闭多个页面

- (void)closeForPageList:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"closeForPageList: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // arguments
    NSArray<NSString *> *pageList = [SJArgumentParser getArrayFromArgs:call.arguments key:@"pageList"];
    // 先完整校验，避免非字符串在 Swift [String] 桥接时导致崩溃。
    BOOL validPageList = pageList != nil;
    for (id pageURL in pageList) {
        if (![pageURL isKindOfClass:[NSString class]]) {
            validPageList = NO;
            break;
        }
    }
    if (!validPageList) {
        result([FlutterError errorWithCode:@"sijia_page_router_invalid_arguments"
                                  message:@"pageList must be an array of strings."
                                  details:nil]);
        return;
    }
    BOOL animated = [SJArgumentParser getBooleanFromArgs:call.arguments key:@"animated" value:YES];
    
    // 向 bridge 发送 close，关闭多个页面
    id<SJPageRouteBridgeDelegate> bridge = [SJPageRouteBridge shared].delegate;
    if (bridge && [bridge respondsToSelector:@selector(closeForPageList:animated:)]) {
        [bridge closeForPageList:pageList animated:animated];
    }
    
    // Result
    result(@(YES));
}

#pragma mark - 返回到某个页面

- (void)backToPageURL:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"backToPageURL: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // arguments
    NSString *pageURL = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageURL" value:@""];
    BOOL animated = [SJArgumentParser getBooleanFromArgs:call.arguments key:@"animated" value:YES];
    
    // 向 bridge 发送 back，返回到某个页面
    id<SJPageRouteBridgeDelegate> bridge = [SJPageRouteBridge shared].delegate;
    if (bridge && [bridge respondsToSelector:@selector(backToPageURL:animated:)]) {
        [bridge backToPageURL:pageURL animated:animated];
    }
    
    // Result
    result(@(YES));
}

#pragma mark - 查找页面，返回PageId，为空(空串)则不存在

- (void)findForPageURL:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"findForPageURL: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // arguments
    NSString *pageURL = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageURL" value:@""];
    
    // 向 bridge 发送 find，查找页面
    id<SJPageRouteBridgeDelegate> bridge = [SJPageRouteBridge shared].delegate;
    if (bridge && [bridge respondsToSelector:@selector(findForPageURL:)]) {
        NSString *pageId = [bridge findForPageURL:pageURL];
        result(pageId ?: @"");
    } else {
        result(@"");
    }
}

#pragma mark - Flutter Navigator

- (void)flutterRouteEvent:(FlutterMethodCall *)call result:(FlutterResult)result {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterRouteEvent: %@ = %@", call.method, call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    NSString *hostPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"hostPageId" value:@""];
    SJPageManager *manager = [SJPageManager shared];
    if ([call.method isEqualToString:@"FlutterNavigator-didStopUserGesture"] && hostPageId.length == 0) {
        for (NSViewController *candidate in [manager getAllPages]) {
            if ([candidate isKindOfClass:SJFlutterViewController.class] &&
                [(SJFlutterViewController *)candidate getPagePlugin] == self) {
                hostPageId = [(SJFlutterViewController *)candidate getPageId];
                break;
            }
        }
    }
    id<SJPage> page = [manager page:hostPageId];
    SJFlutterViewController *controller = [page isKindOfClass:SJFlutterViewController.class] ? (SJFlutterViewController *)page : nil;
    if ([SJPageRoutePlugin getPagePlugin:[manager engine:hostPageId]] != self) {
        controller = nil;
    }
    NSString *name = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageName"];
    NSString *previous = [SJArgumentParser getStringFromArgs:call.arguments key:@"prevPageName"];
    NSString *previousId = [SJArgumentParser getStringFromArgs:call.arguments key:@"prevPageId" value:@""];
    NSString *pageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageId" value:@""];
    if ([call.method isEqualToString:@"FlutterNavigator-didPush"]) {
        [controller flutterDidPushWithPageId:pageId pageName:name prevPageId:previousId prevPageName:previous];
    } else if ([call.method isEqualToString:@"FlutterNavigator-didPop"]) {
        [controller flutterDidPopWithPageId:pageId pageName:name prevPageId:previousId prevPageName:previous];
    } else if ([call.method isEqualToString:@"FlutterNavigator-didRemove"]) {
        [controller flutterDidRemoveWithPageId:pageId pageName:name prevPageId:previousId prevPageName:previous];
    } else if ([call.method isEqualToString:@"FlutterNavigator-didReplace"]) {
        NSString *newPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"newPageId" value:@""];
        NSString *oldPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"oldPageId" value:@""];
        NSString *newName = [SJArgumentParser getStringFromArgs:call.arguments key:@"newPageName"];
        NSString *oldName = [SJArgumentParser getStringFromArgs:call.arguments key:@"oldPageName"];
        [controller flutterDidReplaceWithNewPageId:newPageId newPageName:newName oldPageId:oldPageId oldPageName:oldName];
    } else if ([call.method isEqualToString:@"FlutterNavigator-didStartUserGesture"]) {
        [controller flutterDidStartUserGestureWithPageId:pageId pageName:name prevPageId:previousId prevPageName:previous];
    } else if ([call.method isEqualToString:@"FlutterNavigator-didStopUserGesture"]) {
        [controller flutterDidStopUserGesture];
    } else {
        result(FlutterMethodNotImplemented);
        return;
    }
    result(@(controller != nil));
}

#pragma mark - <SJPageRoutePluginDelegate> Call

- (void)sendEventToFlutter:(NSString *)name info:(NSDictionary *)info {
    [SJMainThread sync:^{
        if (!self.engineDetached) {
            [super sendEventToFlutter:name info:info];
        }
    }];
}

- (void)onCreateWithPageId:(NSString *)pageId pageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    NSDictionary *event = @{@"pageId":pageId, @"pageRouteRequest":[pageRouteRequest toMap] ?: @{}};
    [self sendEventToFlutter:@"onCreate" info:event];
}

- (void)onDestroyWithPageId:(NSString *)requestedPageId {
    NSString *pageId = [requestedPageId copy];
    [SJMainThread run:^{
        if (self.engineDetached) {
            return;
        }
        FlutterEngine *engine = [[SJPageManager shared] engine:pageId];
        if (engine == nil || [SJPageRoutePlugin getPagePlugin:engine] != self || self.pendingDestroyPageIds[pageId] != nil) {
            return;
        }
        SJPagePendingDestroy *pending = [SJPagePendingDestroy new];
        pending.engine = engine;
        self.pendingDestroyPageIds[pageId] = pending;

        // 只弱持有引擎和插件；旧超时任务不能移除同 ID 后续登记的引擎。
        __weak SJPageRoutePlugin *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            SJPageManager *manager = [SJPageManager shared];
            SJPageRoutePlugin *plugin = weakSelf;
            if (plugin == nil || plugin.pendingDestroyPageIds[pageId] != pending || pending.acknowledged) {
                return;
            }
            [plugin.pendingDestroyPageIds removeObjectForKey:pageId];
            FlutterEngine *registered = [manager engine:pageId];
            if (registered != nil && registered == pending.engine && [SJPageRoutePlugin getPagePlugin:registered] == plugin) {
                [SJPageRouteLog logE:[NSString stringWithFormat:@"onDestroy acknowledgement timed out: %@", pageId] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
                [manager removeEngineForPageId:pageId];
            }
        });
        [self sendEventToFlutter:@"onDestroy" info:@{@"pageId": pageId}];
    }];
}

- (void)acknowledgeDestroy:(FlutterMethodCall *)call result:(FlutterResult)result {
    [SJMainThread run:^{
        NSDictionary *arguments = [call.arguments isKindOfClass:NSDictionary.class] ? call.arguments : @{};
        id requestedPageId = arguments[@"pageId"];
        NSString *pageId = [requestedPageId isKindOfClass:NSString.class] ? [requestedPageId copy] : nil;
        SJPageManager *manager = [SJPageManager shared];
        SJPagePendingDestroy *pending = pageId.length > 0 ? self.pendingDestroyPageIds[pageId] : nil;
        FlutterEngine *engine = pageId.length > 0 ? [manager engine:pageId] : nil;
        BOOL accepted = pending != nil && !pending.acknowledged && engine != nil &&
            engine == pending.engine && [SJPageRoutePlugin getPagePlugin:engine] == self;
        if (accepted) {
            // result 可重入；先标记，重复 ACK 或 onDestroy 不会重复消费本次销毁。
            pending.acknowledged = YES;
        }
        result(@(accepted));
        if (accepted) {
            [self releaseEngineForDestroyWithPageId:pageId pending:pending];
        }
    }];
}

- (void)releaseEngineForDestroyWithPageId:(NSString *)requestedPageId pending:(SJPagePendingDestroy *)pending {
    NSString *pageId = [requestedPageId copy];
    // 先回复确认，当前 Flutter 消息处理退出后再解除保活。
    __weak SJPageRoutePlugin *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        SJPageRoutePlugin *plugin = weakSelf;
        SJPageManager *manager = [SJPageManager shared];
        if (plugin == nil || plugin.pendingDestroyPageIds[pageId] != pending) {
            return;
        }
        [plugin.pendingDestroyPageIds removeObjectForKey:pageId];
        FlutterEngine *engine = [manager engine:pageId];
        if (engine != nil && engine == pending.engine && [SJPageRoutePlugin getPagePlugin:engine] == plugin) {
            [manager removeEngineForPageId:pageId];
        }
    });
}

- (void)onAppearWithPageId:(NSString *)pageId pageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    NSDictionary *event = @{@"pageId":pageId, @"pageRouteRequest":[pageRouteRequest toMap] ?: @{}};
    [self sendEventToFlutter:@"onAppear" info:event];
}

- (void)onDisappearWithPageId:(NSString *)pageId {
    NSDictionary *event = @{@"pageId":pageId};
    [self sendEventToFlutter:@"onDisappear" info:event];
}

- (void)onResultWithName:(NSString *)name info:(NSDictionary *)info pageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    NSDictionary *event = @{@"name":name?:@"", @"info":info?:@{}, @"pageRouteRequest": pageRouteRequest?[pageRouteRequest toMap]:@{}};
    [self sendEventToFlutter:@"onResult" info:event];
}

@end
