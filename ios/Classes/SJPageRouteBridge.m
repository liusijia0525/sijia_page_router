//
//  SJPageRouteBridge.m
//  sijia_page_router
//
//  Created by Sijia on 2022/09/26.
//

#import "SJPageRouteBridge.h"

@implementation SJPageRouteBridge

#pragma mark - Instance

+ (instancetype _Nonnull)shared {
    static SJPageRouteBridge *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

@end
