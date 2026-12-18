#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJNavigationController : UINavigationController <UIGestureRecognizerDelegate, UINavigationControllerDelegate>

// Subclasses overriding these callbacks should call super to preserve gesture handling.
- (void)navigationController:(UINavigationController *)navigationController
      willShowViewController:(UIViewController *)viewController
                     animated:(BOOL)animated;
- (void)navigationController:(UINavigationController *)navigationController
       didShowViewController:(UIViewController *)viewController
                     animated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
