#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJNavigationTransitioning : NSObject <UIViewControllerAnimatedTransitioning>

@property (nonatomic, strong, readonly) UIPercentDrivenInteractiveTransition *interactionController;

- (instancetype)initWithDirection:(CGFloat)direction NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (void)updateWithGesture:(UIPanGestureRecognizer *)gesture inView:(UIView *)view;
- (void)endWithGesture:(UIPanGestureRecognizer *)gesture inView:(UIView *)view;

@end

NS_ASSUME_NONNULL_END
