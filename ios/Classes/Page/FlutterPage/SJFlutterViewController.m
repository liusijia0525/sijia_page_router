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
#import "SJFlutterEngineManager.h"
#import "SJPageRouteLog.h"
#import "SJFlutterViewController+SharedEngine.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJFlutterViewController";

@interface SJFlutterViewController ()

// 页面标识
@property (nonatomic, copy) NSString *pageId;
// 页面信息
@property (nonatomic, strong) SJPageRouteRequest *pageRouteRequest;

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
    if ([[SJFlutterEngineManager shared] useSharedEngine]) {
        [[SJFlutterEngineManager shared] sharedEngine].viewController = nil;
    }
    self = [super initWithEngine:engine nibName:nil bundle:nil];
    if (self) {
        [self setPageId:pageId];
        [self setPageRouteRequest:pageRouteRequest];
        
        // 页面管理
        [[SJPageManager shared] addPage:self];
        [[SJPageManager shared] addEngine:engine forPageId:[self getPageId]];
        
        // 混合栈，Flutter路由
        _flutterRouteList = [NSMutableArray array];
        
        // 在present页面时，默认是全屏，如此可以触发底层VC的页面事件，否则不会触发而导致异常。
        self.modalPresentationStyle = UIModalPresentationFullScreen;
    }
    return self;
}

#pragma mark - UIViewController

- (void)viewDidLoad {
    [self attachSharedEngine];
    [super viewDidLoad];
    
    // 背景
    self.view.backgroundColor = [UIColor whiteColor];
    
    // 启动闪屏
    if (![self loadDefaultSplashScreenView]) {
        self.splashScreenView = [[UIView alloc] initWithFrame:self.view.frame];
        [self.splashScreenView setBackgroundColor:self.view.backgroundColor];
    }
    
    // onCreate
    SJPageRoutePlugin *pagePlugin = [self getPagePlugin];
    if (pagePlugin) {
        [pagePlugin onCreateWithPageId:[self getPageId] pageRouteRequest:[self getPageRouteRequest]];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [self attachSharedEngine];
    [super viewWillAppear:animated];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    
    // onAppear
    SJPageRoutePlugin *pagePlugin = [self getPagePlugin];
    if (pagePlugin) {
        [pagePlugin onAppearWithPageId:[self getPageId] pageRouteRequest:[self getPageRouteRequest]];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self restoreSharedEngineAfterInteractiveDismissal];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    
    // onDisappear
    SJPageRoutePlugin *pagePlugin = [self getPagePlugin];
    if (pagePlugin) {
        [pagePlugin onDisappearWithPageId:[self getPageId]];
    }
}

- (UIEdgeInsets)paddingEdgeInsets {
    UIEdgeInsets padding = UIEdgeInsetsZero;
    if (@available(iOS 11, *)) {
        padding = UIEdgeInsetsMake(0, self.view.safeAreaInsets.left, self.view.safeAreaInsets.bottom, self.view.safeAreaInsets.right);
    }
    return padding;
}

#pragma mark - FlutterEngine

- (FlutterEngine *)getFlutterEngine {
    return [self engine];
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
    UINavigationController *navigationController = self.navigationController;
    if (navigationController == nil || navigationController.topViewController == self) {
        [self _close:animated];
    } else {
        NSMutableArray *vcs = navigationController.viewControllers.mutableCopy;
        [vcs removeObjectIdenticalTo:self];
        [navigationController setViewControllers:vcs animated:NO];
    }
}

- (void)_close:(BOOL)animated {
    UINavigationController *navigationController = self.navigationController;
    if (navigationController.viewControllers.count > 1) {
        [navigationController popViewControllerAnimated:animated];
        return;
    }

    [self dismissFlutterViewControllerAnimated:animated];
}

#pragma mark - Flutter Navigator

- (void)flutterDidPushWithPageId:(NSString *)pageId
                        pageName:(NSString *)pageName
                      prevPageId:(NSString *)prevPageId
                    prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidPush() pageName=%@, prevPageName=%@", pageName, prevPageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    SJFlutterRoute *flutterRoute = [[SJFlutterRoute alloc] initWithPageId:pageId pageName:pageName];
    [self.flutterRouteList addObject:flutterRoute];
}

- (void)flutterDidPopWithPageId:(NSString *)pageId
                       pageName:(NSString *)pageName
                     prevPageId:(NSString *)prevPageId
                   prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidPop() pageName=%@, prevPageName=%@", pageName, prevPageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    if (self.flutterRouteList.count > 0) {
        [self.flutterRouteList removeLastObject];
    }
}

- (void)flutterDidRemoveWithPageId:(NSString *)pageId
                          pageName:(NSString *)pageName
                        prevPageId:(NSString *)prevPageId
                      prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidRemove() pageName=%@, prevPageName=%@", pageName, prevPageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    NSMutableArray<SJFlutterRoute *> *routes = self.flutterRouteList;
    NSUInteger matchedIndex = NSNotFound;
    // 路由栈按名称记录，重名时优先匹配前序，否则回退到最新的同名记录。
    for (NSUInteger i = routes.count; i > 0; i--) {
        NSUInteger index = i - 1;
        SJFlutterRoute *route = routes[index];
        if ([route.pageId isEqualToString:pageId] && [route.pageName isEqualToString:pageName]) {
            if (matchedIndex == NSNotFound) {
                matchedIndex = index;
            }
            // 前序可能表示首项
            if ((index == 0 && prevPageName == nil)) {
                matchedIndex = index;
                break;
            }
            // 验证 Prev Page
            if (index > 0) {
                SJFlutterRoute *prevRoute = routes[index-1];
                if ([prevRoute.pageId isEqualToString:prevPageId] && [prevRoute.pageName isEqualToString:prevPageName]) {
                    matchedIndex = index;
                    break;
                }
            }
        }
    }
    if (matchedIndex != NSNotFound) {
        [routes removeObjectAtIndex:matchedIndex];
    }
}

- (void)flutterDidReplaceWithNewPageId:(NSString *)newPageId
                           newPageName:(NSString *)newPageName
                             oldPageId:(NSString *)oldPageId
                           oldPageName:(NSString *)oldPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidReplace() newPageName=%@, oldPageName=%@", newPageName, oldPageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    NSMutableArray<SJFlutterRoute *> *routes = self.flutterRouteList;
    // 按名称替换最新的同名记录，保留位置与数量。
    for (NSUInteger i = routes.count; i > 0; i--) {
        NSUInteger index = i - 1;
        SJFlutterRoute *route = routes[index];
        if ([route.pageId isEqualToString:oldPageId] && [route.pageName isEqualToString:oldPageName]) {
            SJFlutterRoute *flutterRoute = [[SJFlutterRoute alloc] initWithPageId:newPageId pageName:newPageName];
            [routes replaceObjectAtIndex:index withObject:flutterRoute];
            break;
        }
    }
}

- (void)flutterDidStartUserGestureWithPageId:(NSString *)pageId
                                    pageName:(NSString *)pageName
                                  prevPageId:(NSString *)prevPageId
                                prevPageName:(NSString *)prevPageName {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidStartUserGesture() pageName=%@, prevPageName=%@", pageName, prevPageName] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
}

- (void)flutterDidStopUserGesture {
    [SJPageRouteLog logD:[NSString stringWithFormat:@"flutterDidStopUserGesture()"] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
}

#pragma mark - Flutter Page

- (BOOL)containsFlutterPage:(NSString *)pageId {
    BOOL ok = NO;
    @synchronized (self.flutterRouteList) {
        for (NSUInteger i=0; i<self.flutterRouteList.count; i++) {
            SJFlutterRoute *flutterRoute = self.flutterRouteList[i];
            if ([flutterRoute.pageId isEqualToString:pageId]) {
                ok = YES;
                break;
            }
        }
    }
    return ok;
}

@end

@implementation SJFlutterRoute

- (instancetype _Nonnull)initWithPageId:(NSString * _Nonnull)pageId pageName:(NSString * _Nonnull)pageName {
    self = [super init];
    if (self) {
        _pageId = pageId ?: @"";
        _pageName = pageName ?: @"";
    }
    return self;
}

@end
