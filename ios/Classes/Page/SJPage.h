//
//  SJPage.h
//  sijia_page_router
//
//  Created by Sijia on 2024/4/11.
//

#import <Foundation/Foundation.h>
#import "SJPageRouteRequest.h"

NS_ASSUME_NONNULL_BEGIN

@protocol SJPage <NSObject>

#pragma mark - pageId

- (NSString * _Nonnull)getPageId NS_SWIFT_NAME(getPageId());
- (void)setPageId:(NSString * _Nonnull)pageId NS_SWIFT_NAME(setPageId(_:));

#pragma mark - pageRouteRequest

- (SJPageRouteRequest * _Nonnull)getPageRouteRequest;
- (void)setPageRouteRequest:(SJPageRouteRequest * _Nonnull)pageRouteRequest;

#pragma mark - onResult

- (void)onResultWithName:(NSString * _Nonnull)name info:(NSDictionary * _Nullable)info pageRouteRequest:(SJPageRouteRequest * _Nullable)pageRouteRequest;

#pragma mark - close

- (void)close:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
