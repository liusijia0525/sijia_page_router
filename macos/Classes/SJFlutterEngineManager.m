#import "SJFlutterEngineManager.h"
#import <sijia_base_kit/SJMainThread.h>

@implementation SJFlutterEngineManager

+ (instancetype)shared {
    static SJFlutterEngineManager *manager;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[SJFlutterEngineManager alloc] init];
    });
    return manager;
}

- (nullable FlutterEngine *)makeEngine {
    return [self makeEngineWithInitialRoute:@"/"];
}

- (nullable FlutterEngine *)makeEngineWithInitialRoute:(NSString *)initialRoute {
    return [self makeEngineWithEntrypointArguments:@[initialRoute]];
}

- (nullable FlutterEngine *)makeEngineWithEntrypointArguments:(nullable NSArray<NSString *> *)arguments {
    __block FlutterEngine *engine;
    [SJMainThread sync:^{
        NSString *name = [NSString stringWithFormat:@"Sijia-Window-%@", NSUUID.UUID.UUIDString];
        engine = [self _startEngineWithName:name entrypointArguments:arguments];
    }];
    return engine;
}

#pragma mark -

- (nullable FlutterEngine *)_startEngineWithName:(NSString *)name
                             entrypointArguments:(nullable NSArray<NSString *> *)arguments {
    FlutterDartProject *project = nil;
    if (arguments != nil) {
        project = [[FlutterDartProject alloc] init];
        project.dartEntrypointArguments = arguments;
    }
    FlutterEngine *engine = [[FlutterEngine alloc] initWithName:name
                                                        project:project
                                         allowHeadlessExecution:YES];
    if (![engine runWithEntrypoint:nil]) {
        [engine shutDownEngine];
        return nil;
    }
    return engine;
}

@end
