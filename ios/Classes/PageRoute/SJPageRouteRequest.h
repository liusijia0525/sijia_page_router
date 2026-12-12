//
//  SJPageRouteRequest.h
//  sijia_page_router
//
//  Created by Sijia on 2022/09/21.
//

#import <Foundation/Foundation.h>
#import "SJPageRouteOptions.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^SJPageRouteResponse)(NSString *name, NSDictionary *info);

@interface SJPageRouteRequest : NSObject

// Open info
@property (nonatomic, strong, readonly, nonnull) NSString           *url;
@property (nonatomic, strong, readonly, nonnull) NSDictionary       *body;
@property (nonatomic, strong, readonly, nonnull) SJPageRouteOptions *options;
// Open url
@property (nonatomic, strong, readonly, nonnull) NSString     *urlHeadPart;
@property (nonatomic, strong, readonly, nonnull) NSString     *urlHostPath;
@property (nonatomic, strong, readonly, nonnull) NSDictionary *urlQuery;
// Open allQuery(urlQuery+body)
@property (nonatomic, strong, readonly, nonnull) NSDictionary *allQuery;
// Open callback
@property (nonatomic, strong, nullable) NSString           *fromPageId;
@property (nonatomic, strong, nullable) NSString           *fromFuncId;
@property (nonatomic, copy,   nullable) SJPageRouteResponse onResult;

#pragma mark - init
- (id)initWithUrl:(NSString * _Nonnull)url;
- (id)initWithUrl:(NSString * _Nonnull)url body:(NSDictionary * _Nullable)body;
- (id)initWithCallArguments:(NSDictionary * _Nonnull)arguments;

#pragma mark - to Json
- (NSDictionary * _Nonnull)toMap;

#pragma mark - all query
- (NSObject * _Nullable)queryObjectForKey:(NSString * _Nonnull)key;
- (NSString * _Nullable)queryStringForKey:(NSString * _Nonnull)key;
- (NSString * _Nonnull)queryStringForKey:(NSString * _Nonnull)key value:(NSString * _Nonnull)value;
- (BOOL)queryBoolForKey:(NSString * _Nonnull)key value:(BOOL)value;
- (NSInteger)queryIntForKey:(NSString * _Nonnull)key value:(NSInteger)value;
- (double)queryFloatForKey:(NSString * _Nonnull)key value:(double)value;
- (NSDictionary * _Nullable)queryMapForKey:(NSString * _Nonnull)key;
- (NSArray * _Nullable)queryListForKey:(NSString * _Nonnull)key;

#pragma mark - 是否是：Flutter
- (BOOL)isFlutter;

#pragma mark - 是否是：Web
- (BOOL)isWeb;

@end

NS_ASSUME_NONNULL_END
