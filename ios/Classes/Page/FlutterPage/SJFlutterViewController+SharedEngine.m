//
//  SJFlutterViewController+SharedEngine.m
//  sijia_page_router
//
//  Created by Sijia on 2026/12/8.
//

#import "SJFlutterViewController+SharedEngine.h"
#import "SJFlutterEngineManager.h"
#import "SJPageManager.h"
#import "SJPageRoutePlugin.h"

// Rendering hooks implemented by FlutterViewController outside its public header.
@interface FlutterViewController (SJSharedEngineRendering)
- (void)surfaceUpdated:(BOOL)appeared;
- (void)updateViewportMetricsIfNeeded;
@end

// 当前页面关闭后，检查前一个页面是否恢复了 engine 挂载
static void SJSharedEngineResumePage(FlutterEngine *engine, UIWindow *window, SJFlutterViewController *dismissedPage, BOOL wasPresented) {
    FlutterViewController *owner = engine.viewController;
    if (!window || (owner && owner != dismissedPage)) {
        return;
    }

    UIViewController *top = [SJPageManager getTopViewControllerInWindow:window];
    if (top == dismissedPage || ![top isKindOfClass:[SJFlutterViewController class]] ||
        top.viewIfLoaded.window != window) {
        return;
    }

    SJFlutterViewController *page = (SJFlutterViewController *)top;
    [page attachSharedEngine];
    [page updateViewportMetricsIfNeeded];

    // A covered controller can stay appeared while the sheet owns the shared engine.
    if (wasPresented) {
        [[page getPagePlugin] onAppearWithPageId:[page getPageId] pageRouteRequest:[page getPageRouteRequest]];
    }

    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        return;
    }
    if (@available(iOS 13.0, *)) {
        UIWindowScene *scene = window.windowScene;
        if (scene && scene.activationState != UISceneActivationStateForegroundActive) {
            return;
        }
    }
    [page surfaceUpdated:YES];
    [engine.lifecycleChannel sendMessage:@"AppLifecycleState.resumed"];
}

// Flutter 单引擎实现
@implementation SJFlutterViewController (SharedEngine)

- (BOOL)useSharedEngine {
    return [[SJFlutterEngineManager shared] useSharedEngine];
}

- (FlutterEngine *)getSharedEngine {
    return [[SJFlutterEngineManager shared] sharedEngine];
}

- (void)attachSharedEngine {
    if ([self useSharedEngine]) {
        if ([self getSharedEngine].viewController != self) {
            [self getSharedEngine].viewController = self;
        }
    }
}

- (void)detachSharedEngine {
    if ([self useSharedEngine]) {
        if ([self getSharedEngine].viewController == self) {
            [self surfaceUpdated:NO];
            [self getSharedEngine].viewController = nil;
        }
    }
}

- (void)dismissFlutterViewControllerAnimated:(BOOL)animated {
    UIViewController *target = self.navigationController ?: self;
    if (![self useSharedEngine]) {
        [target dismissViewControllerAnimated:animated completion:nil];
        return;
    }

    UIViewController *presenter = target.presentingViewController;
    BOOL isPresented = presenter != nil;
    
    FlutterEngine *engine = [self getSharedEngine];
    UIWindow *window = target.viewIfLoaded.window;
    if (engine.viewController != self || !window) {
        [target dismissViewControllerAnimated:animated completion:nil];
        return;
    }

    // OverFullScreen can reveal the presenting page without another viewWillAppear.
    __weak UIWindow *weakWindow = window;
    __weak SJFlutterViewController *weakDismissedFlutterVC = self;
    [target dismissViewControllerAnimated:animated completion:^{
        SJSharedEngineResumePage(engine, weakWindow, weakDismissedFlutterVC, isPresented);
    }];
}

- (void)restoreSharedEngineAfterInteractiveDismissal {
    if (![self useSharedEngine]) {
        return;
    }

    UIViewController *target = self.navigationController ?: self;
    UIWindow *window = target.viewIfLoaded.window;
    id<UIViewControllerTransitionCoordinator> transition = target.transitionCoordinator;
    FlutterEngine *engine = [self getSharedEngine];
    if (!window || !target.presentingViewController || !transition.initiallyInteractive ||
        engine.viewController != self) {
        return;
    }

    __weak UIViewController *weakTarget = target;
    __weak UIWindow *weakWindow = window;
    __weak SJFlutterViewController *weakDismissedFlutterVC = self;
    [transition animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        if (context.isCancelled) {
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            // A pop inside the presented navigation controller leaves the modal presented.
            if (!weakTarget.presentingViewController) {
                SJSharedEngineResumePage(engine, weakWindow, weakDismissedFlutterVC, YES);
            }
        });
    }];
}

// Rendering hooks implemented by FlutterViewController outside its public header.
- (void)surfaceUpdated:(BOOL)appeared {
    if ([self useSharedEngine]) {
        if ([self getSharedEngine].viewController == self) {
            [super surfaceUpdated:appeared];
        }
    } else {
        [super surfaceUpdated:appeared];
    }
}

// Rendering hooks implemented by FlutterViewController outside its public header.
- (void)updateViewportMetricsIfNeeded {
    if ([self useSharedEngine]) {
        if ([self getSharedEngine].viewController == self) {
            [super updateViewportMetricsIfNeeded];
        }
    } else {
        [super updateViewportMetricsIfNeeded];
    }
}

@end

