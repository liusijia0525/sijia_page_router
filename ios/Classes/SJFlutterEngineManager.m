//
//  SJFlutterEngineManager.m
//  sijia_page_router
//
//  Created by Sijia on 2026/11/30.
//

#import "SJFlutterEngineManager.h"
#import "SJFlutterViewController.h"
#import <sijia_base_kit/SJMainThread.h>

@interface SJFlutterEngineManager()

@property (nonatomic, strong, nullable) FlutterEngineGroup *multipleEngineGroup;
@property (nonatomic, strong, nullable) FlutterEngine *singleEngine;

@end

@implementation SJFlutterEngineManager

#pragma mark - Instance

+ (instancetype)shared {
    static SJFlutterEngineManager *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

- (id)init {
    self = [super init];
    if (self) {
        // 打开 Product → Scheme → Edit Scheme… → Run → Arguments → Environment Variables
        _useSharedEngine = [@"SharedEngine" isEqual:[[[NSProcessInfo processInfo] environment] objectForKey:@"SJ_ROUTER_ENGINE_MODE"]];
    }
    return self;
}

#pragma mark - Multiple Engine

- (nonnull FlutterEngine *)makeEngine {
    return [self makeEngineWithInitialRoute:@"/"];
}

- (nonnull FlutterEngine *)makeEngineWithInitialRoute:(NSString *)initialRoute {
    __block FlutterEngine *engine = nil;
    [SJMainThread sync:^{
        if (!self.multipleEngineGroup) {
            self.multipleEngineGroup = [[FlutterEngineGroup alloc] initWithName:@"Sijia-Multiple-Engine" project:nil];
        }
        engine = [self.multipleEngineGroup makeEngineWithEntrypoint:@"main" libraryURI:nil initialRoute:initialRoute];
    }];
    return engine;
}

#pragma mark - Single Engine

- (nullable FlutterEngine *)sharedEngine {
    __block FlutterEngine *engine = nil;
    [SJMainThread sync:^{
        if (!self.singleEngine) {
            FlutterEngine *newEngine = [[FlutterEngine alloc] initWithName:@"Sijia-Shared-Engine"
                                                                  project:nil
                                                   allowHeadlessExecution:YES
                                                       restorationEnabled:NO];
            if (![newEngine runWithEntrypoint:@"main" initialRoute:@"/"]) {
                [newEngine destroyContext];
                return;
            }
            self.singleEngine = newEngine;
        }
        engine = self.singleEngine;
    }];
    return engine;
}

- (BOOL)isSharedEngine:(FlutterEngine *)engine {
    return engine != nil && engine == self.singleEngine;
}

@end
