//
//  SJFlutterViewController+SharedEngine.h
//  sijia_page_router
//
//  Created by Sijia on 2026/12/8.
//

#import <Foundation/Foundation.h>
#import "SJFlutterViewController.h"

NS_ASSUME_NONNULL_BEGIN

@interface SJFlutterViewController (SharedEngine)

- (BOOL)useSharedEngine;
- (FlutterEngine *)getSharedEngine;
- (void)attachSharedEngine;
- (void)detachSharedEngine;
- (void)dismissFlutterViewControllerAnimated:(BOOL)animated;
- (void)restoreSharedEngineAfterInteractiveDismissal;

@end

NS_ASSUME_NONNULL_END
