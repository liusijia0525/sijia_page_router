//
//  SJNativeViewController.h
//  sijia_page_router
//
//  Created by Sijia on 2024/4/11.
//

#import "SJPage.h"

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#else
#import <AppKit/AppKit.h>
#import <Cocoa/Cocoa.h>
#endif


NS_ASSUME_NONNULL_BEGIN

@interface SJNativeViewController : NSViewController <SJPage>

#pragma mark - init

- (instancetype _Nonnull)initWithPageId:(NSString * _Nonnull)pageId
                       pageRouteRequest:(SJPageRouteRequest * _Nonnull)pageRouteRequest;

@end

NS_ASSUME_NONNULL_END
