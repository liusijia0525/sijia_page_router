//
//  SJPageManager.m
//  sijia_page_router
//
//  Created by Sijia on 2022/09/28.
//

#import "SJPageManager.h"
#import "SJPageRouteLog.h"
#import <sijia_base_kit/SJMainThread.h>
#import <sijia_base_kit/SJFlutterLifecycle.h>
#import "SJNativeViewController.h"
#import "SJFlutterViewController.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJPageManager";

@interface SJPageManager()

@property (nonatomic, strong) NSPointerArray *pageWeakList;
@property (nonatomic, strong) NSMutableDictionary<NSString *, FlutterEngine *> *pageEngineDict;
@property (nonatomic, strong) dispatch_group_t engineReleaseGroup;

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
        _engineReleaseGroup = dispatch_group_create();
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
        // dealloc 时弱槽位可能已清零，一并移除空槽，避免历史记录累积。
        for (NSUInteger i = self.pageWeakList.count; i > 0; i--) {
            NSUInteger index = i - 1;
            void *pointer = [self.pageWeakList pointerAtIndex:index];
            if (pointer == NULL || pointer == (__bridge void *)page) {
                [self.pageWeakList removePointerAtIndex:index];
            }
        }
    }
}

- (NSArray<NSViewController *> * _Nonnull)getAllPages {
    NSMutableArray *array = [NSMutableArray new];
    @synchronized (self.pageWeakList) {
        for (NSUInteger i=0; i<self.pageWeakList.count; i++) {
            void * pointer = [self.pageWeakList pointerAtIndex:i];
            id<SJPage> page = (__bridge id<SJPage>)(pointer);
            if (page && [page isKindOfClass:[NSViewController class]]) {
                NSViewController *vc = (NSViewController *)page;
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
    for (NSViewController *controller in [self getAllPages]) {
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
        if (self.pageEngineDict[pageId] == nil) {
            dispatch_group_enter(self.engineReleaseGroup);
        }
        self.pageEngineDict[pageId] = engine;
    }];
}

- (void)removeEngineForPageId:(NSString * _Nonnull)requestedPageId {
    NSString *pageId = [requestedPageId copy];
    if (pageId.length == 0) {
        return;
    }
    [SJMainThread run:^{
        FlutterEngine *engine = self.pageEngineDict[pageId];
        if (engine == nil) {
            return;
        }
        [self.pageEngineDict removeObjectForKey:pageId];

        // FlutterViewController 会在自身 dealloc 中脱离引擎，先让该调用栈结束。
        // 先移除本次登记，再延后关闭已取出的引擎，避免下一轮误删同 ID 的新登记。
        dispatch_async(dispatch_get_main_queue(), ^{
            if (engine.viewController == nil && ![self.pageEngineDict.allValues containsObject:engine]) {
                // FlutterMacOS 要求显式 shutdown 后才能回收运行中的 headless engine。
                [SJFlutterLifecycle onEngineWillShutDown:engine];
                [engine shutDownEngine];
            }
            dispatch_group_leave(self.engineReleaseGroup);
        });
    }];
}

- (void)notifyWhenEnginesReleased:(dispatch_block_t)completion {
    dispatch_group_notify(self.engineReleaseGroup, dispatch_get_main_queue(), completion);
}

#pragma mark - App Delegate

+ (id<NSApplicationDelegate> _Nonnull)getAppDelegate {
    return [[NSApplication sharedApplication] delegate];
}

#pragma mark - Window / View Controller

+ (NSWindow * _Nullable)getKeyWindow {
    return [NSApplication sharedApplication].keyWindow;
}

+ (NSViewController * _Nullable)getRootViewController {
    return [self getKeyWindow].contentViewController;
}

+ (NSViewController * _Nullable)getTopViewController {
    return [self getTopViewControllerInWindow:[self getKeyWindow]];
}

+ (NSViewController * _Nullable)getTopViewControllerInWindow:(NSWindow *)window {
    NSViewController *controller = window.contentViewController;
    while (controller) {
        NSViewController *next = controller.presentedViewControllers.lastObject;
        if (next == nil && [controller isKindOfClass:NSTabViewController.class]) {
            NSTabViewController *tabs = (NSTabViewController *)controller;
            NSInteger selectedIndex = tabs.selectedTabViewItemIndex;
            if (selectedIndex >= 0 && selectedIndex < (NSInteger)tabs.tabViewItems.count) {
                next = tabs.tabViewItems[selectedIndex].viewController;
            }
        }
        if (next == nil && controller.childViewControllers.count == 1) {
            next = controller.childViewControllers.firstObject;
        }
        if (next == nil || next == controller) {
            return controller;
        }
        controller = next;
    }
    return nil;
}

@end
