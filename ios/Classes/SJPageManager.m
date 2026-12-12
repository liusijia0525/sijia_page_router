//
//  SJPageManager.m
//  sijia_page_router
//
//  Created by Sijia on 2022/09/28.
//

#import "SJPageManager.h"
#import <sijia_base_kit/SJMainThread.h>
#import "SJNativeViewController.h"
#import "SJFlutterViewController.h"
#import "SJPageRouteLog.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJPageManager";

@interface SJPageManager()

@property (nonatomic, strong) NSPointerArray *pageWeakList;
@property (nonatomic, strong) NSMutableDictionary<NSString *, FlutterEngine *> *pageEngineDict;

@end

@implementation SJPageManager

#pragma mark - 实例

+ (instancetype _Nonnull)shared {
    static SJPageManager *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

- (id)init {
    self = [super init];
    if (self) {
        _pageWeakList = [NSPointerArray weakObjectsPointerArray];
        _pageEngineDict = [NSMutableDictionary new];
        _printDebugLog = NO;
        _scheme = @"sijia";
    }
    return self;
}

#pragma mark - Page Manager

- (void)addPage:(id<SJPage> _Nonnull)page {
    if (page == nil) {
        return;
    }
    
    // [SJPageRouteLog logD:@"addPage" extra:NSStringFromClass([page class]) tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    @synchronized (self.pageWeakList) {
        [self.pageWeakList addPointer:(__bridge void *)page];
    }
}

- (void)removePage:(id<SJPage> _Nonnull)page {
    if (page == nil) {
        return;
    }
    
    // [SJPageRouteLog logD:@"removePage" extra:NSStringFromClass([page class]) tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    @synchronized (self.pageWeakList) {
        // dealloc 时弱槽位可能已清零，反向清理空槽及目标页面，避免历史空槽持续累积。
        for (NSUInteger i = self.pageWeakList.count; i > 0; i--) {
            NSUInteger index = i - 1;
            void *pointer = [self.pageWeakList pointerAtIndex:index];
            if (pointer == NULL || pointer == (__bridge void *)page) {
                [self.pageWeakList removePointerAtIndex:index];
            }
        }
    }
}

- (NSArray<UIViewController *> * _Nonnull)getAllPages {
    NSMutableArray *array = [NSMutableArray new];
    @synchronized (self.pageWeakList) {
        for (NSUInteger i=0; i<self.pageWeakList.count; i++) {
            void * pointer = [self.pageWeakList pointerAtIndex:i];
            id<SJPage> page = (__bridge id<SJPage>)(pointer);
            if (page && [page isKindOfClass:[UIViewController class]]) {
                UIViewController *vc = (UIViewController *)page;
                [array addObject:vc];
            }
        }
    }
    return array;
}

- (id<SJPage> _Nullable)page:(NSString * _Nonnull)pageId {
    if (pageId == nil || pageId.length == 0) {
        return nil;
    }
    
    @synchronized (self.pageWeakList) {
        if ([pageId isEqualToString:@"/"]) {
            if (self.pageWeakList.count > 0) {
                void * pointer = [self.pageWeakList pointerAtIndex:0];
                id<SJPage> page = (__bridge id<SJPage>)(pointer);
                return page;
            }
            return nil;
        }
        for (NSUInteger i=0; i<self.pageWeakList.count; i++) {
            void * pointer = [self.pageWeakList pointerAtIndex:i];
            id<SJPage> page = (__bridge id<SJPage>)(pointer);
            if ([pageId isEqualToString:[page getPageId]]) {
                return page;
            }
        }
    }
    return nil;
}

- (id<SJPage> _Nullable)hostPage:(NSString * _Nonnull)flutterPageId {
    if (flutterPageId.length == 0) {
        return nil;
    }
    id<SJPage> page = [self page:flutterPageId];
    if (page) {
        return page;
    }
    for (UIViewController *controller in [self getAllPages]) {
        if ([controller isKindOfClass:SJFlutterViewController.class]) {
            if ([(SJFlutterViewController *)controller containsFlutterPage:flutterPageId]) {
                return (SJFlutterViewController *)controller;
            }
        }
    }
    return nil;
}

- (SJFlutterViewController * _Nullable)flutterHostPageForPlugin:(SJPageRoutePlugin * _Nonnull)plugin {
    if (plugin == nil) {
        return nil;
    }
    
    @synchronized (self.pageWeakList) {
        for (NSUInteger i=0; i<self.pageWeakList.count; i++) {
            void * pointer = [self.pageWeakList pointerAtIndex:i];
            id<SJPage> page = (__bridge id<SJPage>)(pointer);
            if (page && [page isKindOfClass:[SJFlutterViewController class]]) {
                SJFlutterViewController *flutterVC = (SJFlutterViewController *)page;
                if ([flutterVC getPagePlugin] == plugin) {
                    return flutterVC;
                }
            }
        }
    }
    return nil;
}

#pragma mark - Page Engine

- (FlutterEngine * _Nullable)engine:(NSString * _Nonnull)pageId {
    if (pageId.length == 0) {
        return nil;
    }
    __block FlutterEngine *engine = nil;
    [SJMainThread sync:^{
        engine = self.pageEngineDict[pageId];
    }];
    return engine;
}

- (void)addEngine:(FlutterEngine * _Nonnull)engine forPageId:(NSString * _Nonnull)pageId {
    [SJMainThread sync:^{
        self.pageEngineDict[pageId] = engine;
    }];
}

- (void)removeEngineForPageId:(NSString * _Nonnull)requestedPageId {
    NSString *pageId = [requestedPageId copy];
    [SJMainThread run:^{
        [self.pageEngineDict removeObjectForKey:pageId];
    }];
}

#pragma mark - App Delegate

+ (id<UIApplicationDelegate> _Nonnull)getAppDelegate {
    return [[UIApplication sharedApplication] delegate];
}

#pragma mark - Scene Delegate

+ (id<UISceneDelegate> _Nullable)getSceneDelegate {
    if (@available(ios 13.0, *)) {
        NSSet<UIScene *> *scenes = [[UIApplication sharedApplication] connectedScenes];
        for (UIScene *scene in scenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                if (windowScene.activationState == UISceneActivationStateForegroundActive) {
                    return windowScene.delegate;
                }
            }
        }
    }
    return nil;
}

#pragma mark - Key Window

+ (UIWindow * _Nullable)getKeyWindow {
    if (@available(ios 13.0, *)) {
        NSSet<UIScene *> *scenes = [[UIApplication sharedApplication] connectedScenes];
        for (UIScene *scene in scenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                if (windowScene.activationState == UISceneActivationStateForegroundActive) {
                    NSArray<UIWindow *> *windows = windowScene.windows;
                    for (UIWindow *window in windows) {
                        if (window.isKeyWindow) {
                            return window;
                        }
                    }
                }
            }
        }
    } else {
        return [[UIApplication sharedApplication] keyWindow];
    }
    return nil;
}

#pragma mark - Root VC

+ (UIViewController * _Nullable)getRootViewController {
    UIWindow *keyWindow = [self getKeyWindow];
    if (keyWindow) {
        return keyWindow.rootViewController;
    }
    return nil;
}

#pragma mark - Top VC

+ (UIViewController * _Nullable)getTopViewController {
    return [self getTopViewControllerInWindow:[self getKeyWindow]];
}

+ (UIViewController * _Nullable)getTopViewControllerInWindow:(UIWindow * _Nullable)window {
    UIViewController *root = window.rootViewController;
    return root ? [self findTopViewController:root] : nil;
}

+ (UIViewController * _Nonnull)findTopViewController:(UIViewController * _Nonnull)vc {
    if (vc.presentedViewController) {
        return [self findTopViewController:vc.presentedViewController];
    }

    // UITabBarController
    if ([vc isKindOfClass:[UITabBarController class]]) {
        UITabBarController *tabBarController = (UITabBarController *)vc;
        if (tabBarController.selectedViewController) {
            return [self findTopViewController:tabBarController.selectedViewController];
        }
    }
    
    // UINavigationController
    if ([vc isKindOfClass:[UINavigationController class]]) {
        UINavigationController *navigationController = (UINavigationController *)vc;
        if (navigationController.topViewController) {
            return [self findTopViewController:navigationController.topViewController];
        }
    }
    
    return vc;
}

@end
