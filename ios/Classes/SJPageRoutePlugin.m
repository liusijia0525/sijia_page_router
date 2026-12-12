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
#import "SJPage.h"
#import "SJPageRouteLog.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJPageRoutePlugin";

@interface SJPageRoutePlugin()

@property (nonatomic, strong) NSMutableSet<NSString *> *pendingDestroyPageIds;

@end

@implementation SJPageRoutePlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJPageRoutePlugin *plugin = [[SJPageRoutePlugin alloc] initWithRegistrar:registrar];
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
        _pendingDestroyPageIds = [NSMutableSet new];
    }
    return self;
}

#pragma mark - <FlutterPlugin> On call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"getPlatformVersion" isEqualToString:call.method]) {
        result([@"iOS " stringByAppendingString:[[UIDevice currentDevice] systemVersion]]);
    } else if ([@"getPageInfo" isEqualToString:call.method]) {
        [self getPageInfo:call result:result];
    } else if ([@"getHostPageInfo" isEqualToString:call.method]) {
        [self getHostPageInfo:call result:result];
    } else if ([@"sendPageRouteRespond" isEqualToString:call.method]) {
        [self sendPageRouteRespond:call result:result];
    } else if ([@"open" isEqualToString:call.method]) {
        [self open:call result:result];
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
    } else if ([@"FlutterNavigator-didPush" isEqualToString:call.method]) {
        [self flutterRouteEvent:call result:result];
    } else if ([@"FlutterNavigator-didPop" isEqualToString:call.method]) {
        [self flutterRouteEvent:call result:result];
    } else if ([@"FlutterNavigator-didRemove" isEqualToString:call.method]) {
        [self flutterRouteEvent:call result:result];
    } else if ([@"FlutterNavigator-didReplace" isEqualToString:call.method]) {
        [self flutterRouteEvent:call result:result];
    } else if ([@"FlutterNavigator-didStartUserGesture" isEqualToString:call.method]) {
        [self flutterRouteEvent:call result:result];
    } else if ([@"FlutterNavigator-didStopUserGesture" isEqualToString:call.method]) {
        [self flutterRouteEvent:call result:result];
    } else {
        result(FlutterMethodNotImplemented);
    }
}

#pragma mark - 获取页面信息

- (void)getPageInfo:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"getPageInfo: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    //
    NSString *pageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageId" value:@""];
    id<SJPage> page = [[SJPageManager shared] page:pageId];
    if (page) {
        result(@{@"pageId": page.getPageId, @"pageRouteRequest": [page.getPageRouteRequest toMap]});
        return;
    }
    
    // Result
    result(@{});
}

- (void)getHostPageInfo:(FlutterMethodCall*)call result:(FlutterResult)result {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"getHostPageInfo: = %@", call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    //
    NSString *flutterPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageId" value:@""];
    id<SJPage> page = [[SJPageManager shared] hostPage:flutterPageId];
    if (page) {
        result(@{@"pageId": page.getPageId, @"pageRouteRequest": [page.getPageRouteRequest toMap]});
        return;
    }
    
    // Result
    result(@{});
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
    id<SJPage> page = [[SJPageManager shared] page:pageRouteRequest.fromPageId];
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

#pragma mark - Destroy

- (void)acknowledgeDestroy:(FlutterMethodCall *)call result:(FlutterResult)result {
    [SJMainThread run:^{
        NSDictionary *arguments = [call.arguments isKindOfClass:NSDictionary.class] ? call.arguments : @{};
        id pageId = arguments[@"pageId"];
        SJPageManager *manager = [SJPageManager shared];
        BOOL pending = [pageId isKindOfClass:NSString.class] && [pageId length] > 0 &&
        [self.pendingDestroyPageIds containsObject:pageId] &&
        [SJPageRoutePlugin getPagePlugin:[manager engine:pageId]] == self;
        result(@(pending));
        if (pending) {
            [self releaseEngineForDestroyWithPageId:pageId];
        }
    }];
}

- (void)releaseEngineForDestroyWithPageId:(NSString *)requestedPageId {
    NSString *pageId = [requestedPageId copy];
    // 先回复确认，等待当前 Flutter 消息处理和编码退出后再解除引擎保活。
    dispatch_async(dispatch_get_main_queue(), ^{
        SJPageManager *manager = [SJPageManager shared];
        if ([self.pendingDestroyPageIds containsObject:pageId] &&
            [SJPageRoutePlugin getPagePlugin:[manager engine:pageId]] == self) {
            [self.pendingDestroyPageIds removeObject:pageId];
            [manager removeEngineForPageId:pageId];
        }
    });
}

#pragma mark - Flutter Navigator

- (void)flutterRouteEvent:(FlutterMethodCall *)call result:(FlutterResult)result {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterRouteEvent: %@ = %@", call.method, call.arguments] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // Flutter 容器
    NSString *hostPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"hostPageId" value:@""];
    // Push/Pop
    NSString *pageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageId" value:@""];
    NSString *pageName = [SJArgumentParser getStringFromArgs:call.arguments key:@"pageName" value:@""];
    NSString *prevPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"prevPageId" value:@""];
    NSString *prevPageName = [SJArgumentParser getStringFromArgs:call.arguments key:@"prevPageName" value:@""];
    // Replace
    NSString *newPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"newPageId" value:@""];
    NSString *newPageName = [SJArgumentParser getStringFromArgs:call.arguments key:@"newPageName" value:@""];
    NSString *oldPageId = [SJArgumentParser getStringFromArgs:call.arguments key:@"oldPageId" value:@""];
    NSString *oldPageName = [SJArgumentParser getStringFromArgs:call.arguments key:@"oldPageName" value:@""];
    
    //
    id<SJPage> page = [[SJPageManager shared] page:hostPageId];
    if (page &&  [page isKindOfClass:[SJFlutterViewController class]]) {
        SJFlutterViewController *vc = (SJFlutterViewController *)page;
        if (vc != nil) {
            if ([@"FlutterNavigator-didPush" isEqualToString:call.method]) {
                [vc flutterDidPushWithPageId:pageId pageName:pageName prevPageId:prevPageId prevPageName:prevPageName];
            } else if ([@"FlutterNavigator-didPop" isEqualToString:call.method]) {
                [vc flutterDidPopWithPageId:pageId pageName:pageName prevPageId:prevPageId prevPageName:prevPageName];
            } else if ([@"FlutterNavigator-didRemove" isEqualToString:call.method]) {
                [vc flutterDidRemoveWithPageId:pageId pageName:pageName prevPageId:prevPageId prevPageName:prevPageName];
            } else if ([@"FlutterNavigator-didReplace" isEqualToString:call.method]) {
                [vc flutterDidReplaceWithNewPageId:newPageId newPageName:newPageName oldPageId:oldPageId oldPageName:oldPageName];
            } else if ([@"FlutterNavigator-didStartUserGesture" isEqualToString:call.method]) {
                [vc flutterDidStartUserGestureWithPageId:pageId pageName:pageName prevPageId:prevPageId prevPageName:prevPageName];
            } else if ([@"FlutterNavigator-didStopUserGesture" isEqualToString:call.method]) {
                [vc flutterDidStopUserGesture];
            }
            result(@(YES));
            return;
        }
    }
    
    result(@(NO));
}


#pragma mark - <SJPageRoutePluginDelegate> Call

- (void)onCreateWithPageId:(NSString *)pageId pageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    NSDictionary *event = @{@"pageId":pageId, @"pageRouteRequest":[pageRouteRequest toMap]};
    [self sendEventToFlutter:@"onCreate" info:event];
}

- (void)onDestroyWithPageId:(NSString *)requestedPageId {
    NSString *pageId = [requestedPageId copy];
    [SJMainThread run:^{
        FlutterEngine *engine = [[SJPageManager shared] engine:pageId];
        if (engine == nil || [SJPageRoutePlugin getPagePlugin:engine] != self || [self.pendingDestroyPageIds containsObject:pageId]) {
            return;
        }
        [self.pendingDestroyPageIds addObject:pageId];
        
        // 仅保存页面 ID；收到确认后不再持有 engine 或延长插件生命周期。
        __weak SJPageRoutePlugin *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            SJPageManager *manager = [SJPageManager shared];
            SJPageRoutePlugin *plugin = weakSelf;
            if (plugin == nil || [plugin.pendingDestroyPageIds containsObject:pageId]) {
                [plugin.pendingDestroyPageIds removeObject:pageId];
                if ([manager engine:pageId]) {
                    [SJPageRouteLog logE:[NSString stringWithFormat:@"onDestroy acknowledgement timed out: %@", pageId] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
                    [manager removeEngineForPageId:pageId];
                }
            }
        });
        [self sendEventToFlutter:@"onDestroy" info:@{@"pageId": pageId}];
    }];
}

- (void)onAppearWithPageId:(NSString *)pageId pageRouteRequest:(SJPageRouteRequest * _Nullable)pageRouteRequest {
    NSDictionary *event = @{@"pageId":pageId, @"pageRouteRequest":[pageRouteRequest toMap]};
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
