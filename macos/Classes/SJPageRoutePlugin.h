//
//  SJPageRoutePlugin.h
//  sijia_page_router
//
//  Created by Sijia on 2022/09/22.
//

#import <Foundation/Foundation.h>
#import <sijia_base_kit/SJFlutterPlugin.h>
#import <sijia_base_kit/SJArgumentParser.h>
#import <sijia_base_kit/SJLogBridge.h>
#import "SJPageRouteRequest.h"

#pragma mark - Delegate

@protocol SJPageRoutePluginDelegate <NSObject>

- (void)onCreateWithPageId:(NSString * _Nonnull)pageId pageRouteRequest:(SJPageRouteRequest * _Nullable)pageRouteRequest;
- (void)onDestroyWithPageId:(NSString * _Nonnull)pageId;
- (void)onAppearWithPageId:(NSString * _Nonnull)pageId pageRouteRequest:(SJPageRouteRequest * _Nullable)pageRouteRequest;
- (void)onDisappearWithPageId:(NSString * _Nonnull)pageId;
- (void)onResultWithName:(NSString * _Nonnull)name info:(NSDictionary * _Nullable)info pageRouteRequest:(SJPageRouteRequest * _Nullable)pageRouteRequest;

@end

#pragma mark - Plugin

@interface SJPageRoutePlugin : SJFlutterPlugin <SJPageRoutePluginDelegate>

+ (SJPageRoutePlugin * _Nullable)getPagePlugin:(FlutterEngine * _Nonnull)engine;

// 关闭一个Flutter页面
- (void)popForPageId:(NSString * _Nonnull)pageId result:(FlutterResult _Nonnull)result;

@end
