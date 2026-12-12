//
//  SJFlutterViewController.m
//  sijia_page_router
//
//  Created by Sijia on 2022/09/20.
//

#import "SJFlutterViewController.h"
#import "SJPageManager.h"
#import "SJPageRoutePlugin.h"
#import "SJPageRouteBridge.h"
#import "SJNotificationUtils.h"
#import <sijia_base_kit/SJMainThread.h>
#import "SJPageRouteLog.h"
#import "SJTrackpadBackGesture.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJFlutterViewController";

@implementation SJFlutterRoute
- (instancetype)initWithPageId:(NSString *)pageId pageName:(NSString *)pageName {
    self = [super init];
    if (self) {
        _pageId = [pageId copy] ?: @"";
        _pageName = [pageName copy] ?: @"";
    }
    return self;
}
@end

@interface SJFlutterViewController ()

// 页面标识
@property (nonatomic, copy) NSString *pageId;
// 页面信息
@property (nonatomic, strong) SJPageRouteRequest *pageRouteRequest;
// 页面是否可见
@property (nonatomic, assign, getter=isPageVisible) BOOL pageVisible;
// 触控板滑动返回
@property (nonatomic, strong) SJTrackpadBackGesture *trackpadBackGesture;
@property (nonatomic) BOOL awaitingPopReply;

@end

@implementation SJFlutterViewController

#pragma mark - init

- (void)dealloc {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"dealloc:: %@, %@", NSStringFromClass([self class]), [self getPageId]] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // Page Manager
    [[SJPageManager shared] removePage:self];
    
    // Page
    SJPageRoutePlugin *pagePlugin = [self getPagePlugin];
    if (pagePlugin) {
        [pagePlugin onDestroyWithPageId:[self getPageId]];
    } else {
        [[SJPageManager shared] removeEngineForPageId:[self getPageId]];
    }
}

#pragma mark - init

- (instancetype _Nonnull)initWithPageId:(NSString * _Nonnull)pageId
                       pageRouteRequest:(SJPageRouteRequest * _Nonnull)pageRouteRequest
                                 engine:(FlutterEngine * _Nonnull)engine {
    self = [super initWithEngine:engine nibName:nil bundle:nil];
    if (self) {
        [self setPageId:pageId];
        [self setPageRouteRequest:pageRouteRequest];
        
        // 页面管理
        [[SJPageManager shared] addEngine:engine forPageId:[self getPageId]];
        [[SJPageManager shared] addPage:self];
        
        // 混合栈，Flutter路由
        _flutterRouteList = [NSMutableArray array];
    }
    return self;
}

#pragma mark - NSViewController

- (void)loadView {
    [super loadView];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    // onCreate
    SJPageRoutePlugin *pagePlugin = [self getPagePlugin];
    if (pagePlugin) {
        [pagePlugin onCreateWithPageId:[self getPageId] pageRouteRequest:[self getPageRouteRequest]];
    }
}

- (void)viewWillAppear {
    [super viewWillAppear];
}

- (void)viewDidAppear {
    [super viewDidAppear];
    [self notifyPageAppear];
    if (!self.trackpadBackGesture) {
        __weak typeof(self) weakSelf = self;
        self.trackpadBackGesture = [[SJTrackpadBackGesture alloc] initWithView:self.view canPop:^BOOL {
            return [weakSelf canPop];
        } pop:^{
            [weakSelf popFlutterPage];
        }];
    }
}

- (void)viewWillDisappear {
    [super viewWillDisappear];
}

- (void)viewDidDisappear {
    [super viewDidDisappear];
    self.trackpadBackGesture = nil;
    [self notifyPageDisappear];
}

#pragma mark - Trackpad Back

- (BOOL)canPop {
    return self.isViewLoaded && self.view.window.contentViewController == self && !self.awaitingPopReply &&
    (self.flutterRouteList.count > 1 || self.pageRouteRequest.fromPageId.length > 0);
}

- (void)popFlutterPage {
    if (![self canPop]) {
        return;
    }
    SJPageRoutePlugin *plugin = [self getPagePlugin];
    NSWindow *window = self.view.window;
    if (!plugin || !window.isKeyWindow) {
        return;
    }
    self.awaitingPopReply = YES;
    __weak typeof(self) weakSelf = self;
    __weak NSWindow *originalWindow = window;
    [plugin popForPageId:[self getPageId] result:^(id reply) {
        [SJMainThread run:^{
            typeof(self) controller = weakSelf;
            if (!controller) {
                return;
            }
            controller.awaitingPopReply = NO;
            NSWindow *window = originalWindow;
            if ([reply isEqual:@NO] && window.isKeyWindow && window.contentViewController == controller &&
                controller.flutterRouteList.count <= 1 && controller.pageRouteRequest.fromPageId.length > 0) {
                [controller close:YES];
            }
        }];
    }];
}

#pragma mark - Page Appearance

- (void)notifyPageAppear {
    SJPageRoutePlugin *pagePlugin = [self getPagePlugin];
    if (pagePlugin == nil || self.isPageVisible) {
        return;
    }
    self.pageVisible = YES;
    [pagePlugin onAppearWithPageId:[self getPageId] pageRouteRequest:[self getPageRouteRequest]];
}

- (void)notifyPageDisappear {
    if (!self.isPageVisible) {
        return;
    }
    self.pageVisible = NO;
    [[self getPagePlugin] onDisappearWithPageId:[self getPageId]];
}

#pragma mark - FlutterEngine

- (FlutterEngine *)getFlutterEngine {
    // 宿主登记保留到 Dart 销毁确认。
    return [[SJPageManager shared] engine:[self getPageId]] ?: self.engine;
}

#pragma mark - FlutterPlugin

- (SJPageRoutePlugin *)getPagePlugin {
    return [SJPageRoutePlugin getPagePlugin:[self getFlutterEngine]];
}

#pragma mark - PageId

- (NSString *)getPageId {
    if (_pageId == nil) {
        _pageId = [[NSUUID UUID] UUIDString];
    }
    return _pageId;
}

- (void)setPageId:(NSString *)pageId {
    // 固定页面标识，避免外部可变字符串修改后与引擎映射键失配。
    _pageId = [pageId copy];
}

#pragma mark - PageRouteRequest

- (SJPageRouteRequest *)getPageRouteRequest {
    return _pageRouteRequest;
}

- (void)setPageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    _pageRouteRequest = pageRouteRequest;
}

#pragma mark - 收到返回数据

- (void)onResultWithName:(NSString *)name info:(NSDictionary *)info pageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    // Page
    SJPageRoutePlugin *pagePlugin = [self getPagePlugin];
    if (pagePlugin) {
        [pagePlugin onResultWithName:name info:info pageRouteRequest:pageRouteRequest];
    }
}

#pragma mark - 关闭页面

- (void)close:(BOOL)animated {
    [SJMainThread run:^{
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
            if (!animated) {
                context.duration = 0;
            }
            [self closeViewController];
        } completionHandler:nil];
    }];
}

- (void)closeViewController {
    NSView *view = self.isViewLoaded ? self.view : nil;
    NSViewController *parent = self.parentViewController;
    if (parent) {
        // 标准容器通过自己的移除接口更新 tab/split item，保留其余页面与窗口。
        NSUInteger index = [parent.childViewControllers indexOfObjectIdenticalTo:self];
        if (index != NSNotFound) {
            if (![parent isKindOfClass:[NSTabViewController class]] && ![parent isKindOfClass:[NSSplitViewController class]]) {
                [view removeFromSuperview];
            }
            [parent removeChildViewControllerAtIndex:index];
        }
    } else if (self.presentingViewController) {
        [[SJNotificationUtils shared] sendNotification:@"flutter_dissmissPage" info:@{@"url": [self getPageRouteRequest].urlHeadPart}];
        [self dismissController:self];
    } else {
        NSWindow *window = view.window;
        // 仅关闭本页面独占的根窗口，不关闭承载其他子页面的宿主窗口。
        if (window.contentViewController == self && self.childViewControllers.count == 0) {
            [[SJNotificationUtils shared] sendNotification:@"flutter_dissmissPage" info:@{@"url": [self getPageRouteRequest].urlHeadPart}];
            [window performClose:self];
        }
    }
}

#pragma mark -- Flutter Navigator

- (void)flutterDidPushWithPageId:(NSString *)pageId pageName:(NSString *)pageName
                      prevPageId:(NSString *)prevPageId prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidPush() pageId=%@, pageName=%@", pageId, pageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    [self.flutterRouteList addObject:[[SJFlutterRoute alloc] initWithPageId:pageId pageName:pageName]];
}

- (void)flutterDidPopWithPageId:(NSString *)pageId pageName:(NSString *)pageName
                     prevPageId:(NSString *)prevPageId prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidPop() pageId=%@, pageName=%@", pageId, pageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    NSUInteger index = [self flutterRouteIndexForPageId:pageId];
    if (index != NSNotFound) {
        [self.flutterRouteList removeObjectAtIndex:index];
    }
}

- (void)flutterDidRemoveWithPageId:(NSString *)pageId pageName:(NSString *)pageName
                        prevPageId:(NSString *)prevPageId prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidRemove() pageId=%@, pageName=%@", pageId, pageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    NSUInteger index = [self flutterRouteIndexForPageId:pageId];
    if (index != NSNotFound) {
        [self.flutterRouteList removeObjectAtIndex:index];
    }
}

- (void)flutterDidReplaceWithNewPageId:(NSString *)newPageId newPageName:(NSString *)newPageName oldPageId:(NSString *)oldPageId oldPageName:(NSString *)oldPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidReplace() newPageId=%@, oldPageId=%@", newPageId, oldPageId] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    NSUInteger index = [self flutterRouteIndexForPageId:oldPageId];
    if (index != NSNotFound) {
        self.flutterRouteList[index] = [[SJFlutterRoute alloc] initWithPageId:newPageId pageName:newPageName];
    }
}

- (void)flutterDidStartUserGestureWithPageId:(NSString *)pageId pageName:(NSString *)pageName
                                  prevPageId:(NSString *)prevPageId prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidStartUserGesture() pageId=%@, pageName=%@, prevPageId=%@, prevPageName=%@", pageId, pageName, prevPageId, prevPageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
}

- (void)flutterDidStopUserGesture {
    [SJPageRouteLog logD:@"flutterDidStopUserGesture()" extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
}

#pragma mark - Flutter Page

- (BOOL)containsFlutterPage:(NSString *)pageId {
    return [self flutterRouteIndexForPageId:pageId] != NSNotFound;
}

- (NSUInteger)flutterRouteIndexForPageId:(NSString *)pageId {
    if (pageId.length == 0) {
        return NSNotFound;
    }
    for (NSUInteger i = self.flutterRouteList.count; i > 0; i--) {
        if ([self.flutterRouteList[i - 1].pageId isEqualToString:pageId]) {
            return i - 1;
        }
    }
    return NSNotFound;
}

@end
