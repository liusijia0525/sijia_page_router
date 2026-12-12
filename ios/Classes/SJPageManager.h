//
//  SJPageManager.h
//  sijia_page_router
//
//  Created by Sijia on 2022/09/28.
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "SJPage.h"

@class SJFlutterViewController;
@class SJNativeViewController;
@class SJPageRoutePlugin;
@class FlutterEngine;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Manager

@interface SJPageManager : NSObject

// 是否打印Debug日志
@property (nonatomic, assign) BOOL printDebugLog;
// 页面路由判断
@property (nonatomic, copy, nonnull) NSString *scheme;

+ (instancetype _Nonnull)shared;

#pragma mark - Page
- (void)addPage:(id<SJPage> _Nonnull)page;
- (void)removePage:(id<SJPage> _Nonnull)page;
- (NSArray<UIViewController *> * _Nonnull)getAllPages NS_SWIFT_NAME(getAllPages());
- (id<SJPage> _Nullable)page:(NSString * _Nonnull)pageId NS_SWIFT_NAME(page(for:));
- (id<SJPage> _Nullable)hostPage:(NSString * _Nonnull)flutterPageId NS_SWIFT_NAME(hostPage(for:));
- (SJFlutterViewController * _Nullable)flutterHostPageForPlugin:(SJPageRoutePlugin * _Nonnull)plugin;

#pragma mark - Page Engine
- (FlutterEngine * _Nullable)engine:(NSString * _Nonnull)pageId;
- (void)addEngine:(FlutterEngine * _Nonnull)engine forPageId:(NSString * _Nonnull)pageId;
- (void)removeEngineForPageId:(NSString * _Nonnull)pageId;

#pragma mark - Helper
+ (id<UIApplicationDelegate> _Nonnull)getAppDelegate;
+ (id<UISceneDelegate> _Nullable)getSceneDelegate;
+ (UIWindow * _Nullable)getKeyWindow;
+ (UIViewController * _Nullable)getRootViewController;
+ (UIViewController * _Nullable)getTopViewController;
+ (UIViewController * _Nullable)getTopViewControllerInWindow:(UIWindow * _Nullable)window;

@end

NS_ASSUME_NONNULL_END
