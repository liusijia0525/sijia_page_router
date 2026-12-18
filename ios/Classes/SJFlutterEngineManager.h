//
//  SJFlutterEngineManager.h
//  sijia_page_router
//
//  Created by Sijia on 2026/11/30.
//

#import <Foundation/Foundation.h>

#if TARGET_OS_IPHONE
#import <Flutter/Flutter.h>
#else
#import <FlutterMacOS/FlutterMacOS.h>
#endif

NS_ASSUME_NONNULL_BEGIN

@interface SJFlutterEngineManager : NSObject

/// 是否使用单引擎
@property (nonatomic, assign) BOOL useSharedEngine;

#pragma mark - instance
+ (instancetype)shared;

#pragma mark - Multiple Engine
/// 在主线程创建并启动一个独立引擎。
- (nonnull FlutterEngine *)makeEngine NS_SWIFT_NAME(makeEngine());
- (nonnull FlutterEngine *)makeEngineWithInitialRoute:(NSString *)initialRoute NS_SWIFT_NAME(makeEngine(initialRoute:));

#pragma mark - Single Engine
/// 首次调用在主线程从 main 和 / 启动共享引擎，启动失败时返回 nil。
/// 宿主在主线程注册一次插件，并负责传递页面初始化信息。
- (nullable FlutterEngine *)sharedEngine;
- (BOOL)isSharedEngine:(FlutterEngine *)engine;

@end

NS_ASSUME_NONNULL_END
