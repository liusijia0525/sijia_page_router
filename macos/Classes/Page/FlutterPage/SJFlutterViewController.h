//
//  SJFlutterViewController.h
//  sijia_page_router
//
//  Created by Sijia on 2022/09/20.
//

#import "SJPage.h"

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#import <Flutter/Flutter.h>
#else
#import <AppKit/AppKit.h>
#import <Cocoa/Cocoa.h>
#import <FlutterMacOS/FlutterMacOS.h>
#endif


@class SJPageRoutePlugin;
@class SJFlutterRoute;

NS_ASSUME_NONNULL_BEGIN

@interface SJFlutterViewController : FlutterViewController <SJPage>

// 混合栈，Flutter Route
@property (nonatomic, strong, readonly) NSMutableArray<SJFlutterRoute *> *flutterRouteList;

#pragma mark - init

/// engine 应以 allowHeadlessExecution:YES 创建，以便页面销毁后完成 Dart 销毁确认。
- (instancetype _Nonnull)initWithPageId:(NSString * _Nonnull)pageId
                       pageRouteRequest:(SJPageRouteRequest * _Nonnull)pageRouteRequest
                                 engine:(FlutterEngine * _Nonnull)engine;

#pragma mark - Flutter Plugin

// 获取当前页面的Flutter Plugin
- (SJPageRoutePlugin * _Nullable)getPagePlugin;

/// AppKit containers may report an appearance transition while the view stays mounted.
- (void)notifyPageAppear;
- (void)notifyPageDisappear;

#pragma mark - Flutter Navigator

- (void)flutterDidPushWithPageId:(nullable NSString *)pageId
                        pageName:(nullable NSString *)pageName
                      prevPageId:(nullable NSString *)prevPageId
                    prevPageName:(nullable NSString *)prevPageName;
- (void)flutterDidPopWithPageId:(nullable NSString *)pageId
                       pageName:(nullable NSString *)pageName
                     prevPageId:(nullable NSString *)prevPageId
                   prevPageName:(nullable NSString *)prevPageName;
- (void)flutterDidRemoveWithPageId:(nullable NSString *)pageId
                          pageName:(nullable NSString *)pageName
                        prevPageId:(nullable NSString *)prevPageId
                      prevPageName:(nullable NSString *)prevPageName;
- (void)flutterDidReplaceWithNewPageId:(nullable NSString *)newPageId
                           newPageName:(nullable NSString *)newPageName
                             oldPageId:(nullable NSString *)oldPageId
                           oldPageName:(nullable NSString *)oldPageName;
- (void)flutterDidStartUserGestureWithPageId:(nullable NSString *)pageId
                                    pageName:(nullable NSString *)pageName
                                  prevPageId:(nullable NSString *)prevPageId
                                prevPageName:(nullable NSString *)prevPageName;
- (void)flutterDidStopUserGesture;

#pragma mark - Flutter Page

- (BOOL)containsFlutterPage:(NSString *)pageId;

@end

@interface SJFlutterRoute : NSObject

@property (nonatomic, copy, readonly) NSString *pageId;
@property (nonatomic, copy, readonly) NSString *pageName;

- (instancetype _Nonnull)initWithPageId:(NSString * _Nonnull)pageId pageName:(NSString * _Nonnull)pageName;
@end

NS_ASSUME_NONNULL_END
