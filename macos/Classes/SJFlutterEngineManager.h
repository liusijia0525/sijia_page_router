#import <Foundation/Foundation.h>
#import <FlutterMacOS/FlutterMacOS.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJFlutterEngineManager : NSObject

+ (instancetype)shared;

/// 创建并启动一个独立的引擎。调用方负责注册宿主插件，并在使用完毕后关闭引擎。
- (nullable FlutterEngine *)makeEngine;
/// macOS 通过 Dart 入口参数传递初始页面 ID，宿主从 main(args) 读取。
- (nullable FlutterEngine *)makeEngineWithInitialRoute:(NSString *)initialRoute
    NS_SWIFT_NAME(makeEngine(initialRoute:));
- (nullable FlutterEngine *)makeEngineWithEntrypointArguments:(nullable NSArray<NSString *> *)arguments
    NS_SWIFT_NAME(makeEngine(entrypointArguments:));

@end

NS_ASSUME_NONNULL_END
