#import "SJNavigationTransitioning.h"

@interface SJNavigationTransitioning ()

@property (nonatomic, readonly) CGFloat direction;

@end

@implementation SJNavigationTransitioning

- (instancetype)initWithDirection:(CGFloat)direction {
    self = [super init];
    if (self) {
        _direction = direction;
        _interactionController = [[UIPercentDrivenInteractiveTransition alloc] init];
        _interactionController.completionCurve = UIViewAnimationCurveEaseOut;
    }
    return self;
}

- (CGFloat)progressForGesture:(UIPanGestureRecognizer *)gesture inView:(UIView *)view {
    CGFloat width = CGRectGetWidth(view.bounds);
    CGFloat distance = [gesture translationInView:view].x * self.direction;
    return width > 0 ? MIN(MAX(distance / width, 0), 1) : 0;
}

- (void)updateWithGesture:(UIPanGestureRecognizer *)gesture inView:(UIView *)view {
    [self.interactionController updateInteractiveTransition:[self progressForGesture:gesture inView:view]];
}

- (void)endWithGesture:(UIPanGestureRecognizer *)gesture inView:(UIView *)view {
    CGFloat progress = [self progressForGesture:gesture inView:view];
    CGFloat velocity = [gesture velocityInView:view].x * self.direction;
    if ((progress >= 0.5 && velocity > -450) || (progress >= 0.05 && velocity >= 450)) {
        [self.interactionController finishInteractiveTransition];
    } else {
        [self.interactionController cancelInteractiveTransition];
    }
}

#pragma mark - UIViewControllerAnimatedTransitioning

- (NSTimeInterval)transitionDuration:(nullable id<UIViewControllerContextTransitioning>)transitionContext {
    return 0.35;
}

- (void)animateTransition:(id<UIViewControllerContextTransitioning>)transitionContext {
    UIView *fromView = [transitionContext viewForKey:UITransitionContextFromViewKey];
    UIView *toView = [transitionContext viewForKey:UITransitionContextToViewKey];
    UIViewController *toController = [transitionContext viewControllerForKey:UITransitionContextToViewControllerKey];
    if (!fromView || !toView || !toController) {
        [transitionContext completeTransition:NO];
        return;
    }

    CGRect fromFrame = fromView.frame;
    CGRect toFrame = [transitionContext finalFrameForViewController:toController];
    CGFloat offset = CGRectGetWidth(transitionContext.containerView.bounds) * self.direction;
    toView.frame = CGRectOffset(toFrame, -offset / 3, 0);
    [transitionContext.containerView insertSubview:toView belowSubview:fromView];

    [UIView animateWithDuration:[self transitionDuration:transitionContext]
                          delay:0
                        options:UIViewAnimationOptionCurveLinear
                     animations:^{
        fromView.frame = CGRectOffset(fromFrame, offset, 0);
        toView.frame = toFrame;
    } completion:^(BOOL finished) {
        BOOL cancelled = transitionContext.transitionWasCancelled;
        if (cancelled) {
            fromView.frame = fromFrame;
            toView.frame = toFrame;
        }
        [transitionContext completeTransition:!cancelled];
    }];
}

@end
