//
//  SJPageRouteLog.m
//  sijia_page_router
//
//  Created by Sijia on 2026/12/8.
//

#import "SJPageRouteLog.h"
#import "SJPageManager.h"
#import <sijia_base_kit/SJLogUtils.h>

@implementation SJPageRouteLog

#pragma mark - Debug

+ (void)logD:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag {
    if ([[SJPageManager shared] printDebugLog]) {
        [SJLogUtils logD:msg extra:extra tag:tag];
    }
}

+ (void)logD:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3 {
    if ([[SJPageManager shared] printDebugLog]) {
        [SJLogUtils logD:msg extra:extra tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
    }
}

#pragma mark - Info

+ (void)logI:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag {
    [SJLogUtils logI:msg extra:extra tag:tag tag1:nil tag2:nil tag3:nil];
}

+ (void)logI:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3 {
    [SJLogUtils logI:msg extra:extra tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
}

#pragma mark - Error

+ (void)logE:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag {
    [SJLogUtils logE:msg extra:extra tag:tag tag1:nil tag2:nil tag3:nil];
}

+ (void)logE:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3 {
    [SJLogUtils logE:msg extra:extra tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
}

@end
