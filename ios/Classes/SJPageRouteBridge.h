//
//  SJPageRouteBridge.h
//  sijia_page_router
//
//  Created by Sijia on 2022/09/26.
//

#import <Foundation/Foundation.h>
#import "SJPageRouteRequest.h"

NS_ASSUME_NONNULL_BEGIN

@protocol SJPageRouteBridgeDelegate <NSObject>

// 打开页面
- (void)open:(SJPageRouteRequest * _Nonnull)pageRouteRequest;

// 关闭指定页面
- (void)closeForPageURL:(NSString * _Nonnull)pageURL animated:(BOOL)animated;

// 关闭多个页面
- (void)closeForPageList:(NSArray<NSString *> * _Nonnull)pageList animated:(BOOL)animated;

// 返回到某个页面
- (void)backToPageURL:(NSString * _Nonnull)pageURL animated:(BOOL)animated;

// 查找页面，返回PageId，为空则不存在
- (NSString * _Nullable)findForPageURL:(NSString * _Nonnull)pageURL;

@end

@interface SJPageRouteBridge : NSObject

@property (nonatomic, weak) id<SJPageRouteBridgeDelegate> delegate;

// Instance
+ (instancetype _Nonnull)shared;

@end

NS_ASSUME_NONNULL_END
