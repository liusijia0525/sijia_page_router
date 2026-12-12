#import "SJNavigationController.h"
#import "SJFlutterViewController.h"
#import "SJNavigationTransitioning.h"
#import <math.h>

@interface SJNavigationController ()

@property (nonatomic, weak) UIViewController *edgeSwipePage;
@property (nonatomic, strong) UIPanGestureRecognizer *flutterEdgeSwipe;
@property (nonatomic, strong) UIScreenEdgePanGestureRecognizer *nativeEdgeSwipe;
@property (nonatomic, strong, nullable) SJNavigationTransitioning *nativePopTransition;

- (void)handleNativeEdgeSwipe:(UIScreenEdgePanGestureRecognizer *)gesture;

@end

@implementation SJNavigationController

- (instancetype)initWithRootViewController:(UIViewController *)rootViewController {
    self = [super initWithRootViewController:rootViewController];
    if (self) {
        self.delegate = self;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        self.delegate = self;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self.view addGestureRecognizer:self.flutterEdgeSwipe];

    self.nativeEdgeSwipe = [[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(handleNativeEdgeSwipe:)];
    self.nativeEdgeSwipe.delegate = self;
    self.nativeEdgeSwipe.enabled = NO;
    [self.view addGestureRecognizer:self.nativeEdgeSwipe];
}

- (CGFloat)nativePopDirection {
    return self.view.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft ? -1 : 1;
}

- (UIPanGestureRecognizer *)flutterEdgeSwipe {
    if (!_flutterEdgeSwipe) {
        _flutterEdgeSwipe = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleEdgeSwipe:)];
        _flutterEdgeSwipe.maximumNumberOfTouches = 1;
        _flutterEdgeSwipe.delegate = self;
        _flutterEdgeSwipe.enabled = NO;
    }
    return _flutterEdgeSwipe;
}

- (BOOL)canCloseFromEdge {
    UIViewController *page = self.topViewController;
    if (![page isKindOfClass:FlutterViewController.class] ||
        self.viewControllers.count <= 1 || self.transitionCoordinator || self.presentedViewController) {
        return NO;
    }

    // Let Flutter handle the swipe while its host contains an internal route.
    if ([page isKindOfClass:SJFlutterViewController.class]) {
        return ((SJFlutterViewController *)page).flutterRouteList.count <= 1;
    }
    return YES;
}

- (void)handleEdgeSwipe:(UIPanGestureRecognizer *)gesture {
    switch (gesture.state) {
        case UIGestureRecognizerStateBegan:
            self.edgeSwipePage = self.topViewController;
            break;
        case UIGestureRecognizerStateEnded: {
            UIViewController *page = self.edgeSwipePage;
            self.edgeSwipePage = nil;
            if (!page || page != self.topViewController || ![self canCloseFromEdge]) {
                break;
            }
            CGFloat distance = [gesture translationInView:self.view].x;
            CGFloat velocity = [gesture velocityInView:self.view].x;
            if (distance >= self.view.bounds.size.width / 4 || (distance >= 24 && velocity >= 450)) {
                [self popViewControllerAnimated:YES];
            }
            break;
        }
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed:
            self.edgeSwipePage = nil;
            break;
        default:
            break;
    }
}

- (void)handleNativeEdgeSwipe:(UIScreenEdgePanGestureRecognizer *)gesture {
    switch (gesture.state) {
        case UIGestureRecognizerStateBegan:
            self.nativePopTransition = [[SJNavigationTransitioning alloc] initWithDirection:[self nativePopDirection]];
            if (![self popViewControllerAnimated:YES]) {
                self.nativePopTransition = nil;
            }
            break;
        case UIGestureRecognizerStateChanged:
            [self.nativePopTransition updateWithGesture:gesture inView:self.view];
            break;
        case UIGestureRecognizerStateEnded: {
            SJNavigationTransitioning *transition = self.nativePopTransition;
            self.nativePopTransition = nil;
            [transition endWithGesture:gesture inView:self.view];
            break;
        }
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed:
            [self.nativePopTransition.interactionController cancelInteractiveTransition];
            self.nativePopTransition = nil;
            break;
        default:
            break;
    }
}

#pragma mark - UIGestureRecognizerDelegate

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    if (gestureRecognizer == self.nativeEdgeSwipe) {
        return YES;
    }
    CGFloat x = [touch locationInView:self.view].x;
    return [self canCloseFromEdge] && x >= 0 && x <= 20;
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (gestureRecognizer == self.nativeEdgeSwipe) {
        return self.viewControllers.count > 1 &&
            ![self.topViewController isKindOfClass:FlutterViewController.class] &&
            !self.transitionCoordinator && !self.presentedViewController;
    }
    if (![gestureRecognizer isKindOfClass:UIPanGestureRecognizer.class]) {
        return NO;
    }
    CGPoint velocity = [(UIPanGestureRecognizer *)gestureRecognizer velocityInView:self.view];
    return [self canCloseFromEdge] && velocity.x > fabs(velocity.y);
}

#pragma mark - UINavigationControllerDelegate

- (void)navigationController:(UINavigationController *)navigationController
      willShowViewController:(UIViewController *)viewController
                     animated:(BOOL)animated {
}

- (void)navigationController:(UINavigationController *)navigationController
       didShowViewController:(UIViewController *)viewController
                     animated:(BOOL)animated {
    BOOL canPop = self.viewControllers.count > 1;
    BOOL isFlutterPage = [viewController isKindOfClass:FlutterViewController.class];
    self.flutterEdgeSwipe.enabled = canPop && isFlutterPage;

    self.nativeEdgeSwipe.edges = [self nativePopDirection] > 0 ? UIRectEdgeLeft : UIRectEdgeRight;
    self.nativeEdgeSwipe.enabled = canPop && !isFlutterPage;
    self.interactivePopGestureRecognizer.enabled = NO;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
    if (@available(iOS 26.0, *)) {
        self.interactiveContentPopGestureRecognizer.enabled = NO;
    }
#endif
}

- (nullable id<UIViewControllerAnimatedTransitioning>)navigationController:(UINavigationController *)navigationController
                                         animationControllerForOperation:(UINavigationControllerOperation)operation
                                                       fromViewController:(UIViewController *)fromViewController
                                                         toViewController:(UIViewController *)toViewController {
    return operation == UINavigationControllerOperationPop ? self.nativePopTransition : nil;
}

- (nullable id<UIViewControllerInteractiveTransitioning>)navigationController:(UINavigationController *)navigationController
                                     interactionControllerForAnimationController:(id<UIViewControllerAnimatedTransitioning>)animationController {
    return self.nativePopTransition.interactionController;
}

@end
