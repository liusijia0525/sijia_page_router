//
//  SJPageRouteOptions.h
//  sijia_page_router
//
//  Created by Sijia on 2022/10/11.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - SJOpenStyle
typedef NS_ENUM(NSUInteger, SJOpenStyle) {
    SJOpenStylePush = 0,
    SJOpenStylePresent,
    SJOpenStylePresentFullScreen,
    SJOpenStyleDialog,
};

#pragma mark - SJPageRouteOptions
@interface SJPageRouteOptions : NSObject

@property (nonatomic, assign) SJOpenStyle openStyle; // 页面打开方式，默认：Push
@property (nonatomic, assign) BOOL        pageBgClear; // 页面背景透明，默认：NO，不透明
@property (nonatomic, copy)   NSString   *pageBgColor; // 页面背景颜色，默认：null
@property (nonatomic, assign) BOOL        darkStatusBar; // 黑色状态栏，默认：YES
@property (nonatomic, assign) BOOL        hideStatusBar; // 隐藏状态栏，默认：false
@property (nonatomic, assign) BOOL        hideBottomBar; // 隐藏底部TabBar，默认：YES
@property (nonatomic, assign) BOOL        hasOpenAnimation; // 是否有打开动画，默认：YES

// 解析：SJOpenStyle
+ (NSString * _Nullable)fromOpenStyle:(SJOpenStyle)openStyle;
+ (SJOpenStyle)toOpenStyle:(NSString * _Nullable)str;

// 解析：SJPageRouteOptions
- (void)fromMap:(NSDictionary * _Nullable)dict;
- (NSDictionary * _Nonnull)toMap;

@end

NS_ASSUME_NONNULL_END
