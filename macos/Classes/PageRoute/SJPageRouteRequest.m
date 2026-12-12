//
//  SJPageRouteRequest.m
//  sijia_page_router
//
//  Created by Sijia on 2022/09/21.
//

#import "SJPageRouteRequest.h"
#import <sijia_base_kit/SJArgumentParser.h>
#import <sijia_base_kit/SJJsonHelper.h>
#import "SJPageManager.h"

@interface SJPageRouteRequest()

// Open Url
@property (nonatomic, strong, readwrite, nonnull) NSString     *urlHeadPart;
@property (nonatomic, strong, readwrite, nonnull) NSString     *urlHostPath;
@property (nonatomic, strong, readwrite, nonnull) NSDictionary *urlQuery;
// Open allQuery(urlQuery+body)
@property (nonatomic, strong, readwrite, nonnull) NSDictionary *allQuery;

@end

@implementation SJPageRouteRequest

#pragma mark - init

- (id)initWithUrl:(NSString * _Nonnull)url {
    self = [super init];
    if (self) {
        _url = [url isKindOfClass:[NSString class]] ? [url copy] : @"";
        _body = @{};
        _options = [[SJPageRouteOptions alloc] init];
        _fromPageId = nil;
        _fromFuncId = nil;
        _onResult = nil;
    }
    return self;
}

- (id)initWithUrl:(NSString * _Nonnull)url body:(NSDictionary * _Nullable)body {
    self = [super init];
    if (self) {
        _url = [url isKindOfClass:[NSString class]] ? [url copy] : @"";
        _body = [body isKindOfClass:[NSDictionary class]] ? [body copy] : @{};
        _options = [[SJPageRouteOptions alloc] init];
        _fromPageId = nil;
        _fromFuncId = nil;
        _onResult = nil;
    }
    return self;
}

- (id)initWithCallArguments:(NSDictionary * _Nonnull)arguments {
    self = [super init];
    if (self) {
        NSDictionary *payload = [arguments isKindOfClass:[NSDictionary class]] ? arguments : @{};
        id url = payload[@"url"];
        _url = [url isKindOfClass:[NSString class]] ? [url copy] : @"";
        _body = [[SJArgumentParser getDictionaryFromArgs:payload key:@"body"] copy] ?: @{};
        _options = [[SJPageRouteOptions alloc] init];
        [_options fromMap:[SJArgumentParser getDictionaryFromArgs:payload key:@"options"]];
        NSString *fromPageId = [SJArgumentParser getStringFromArgs:payload key:@"fromPageId" value:@""];
        if (fromPageId && fromPageId.length > 0) {
            _fromPageId = fromPageId;
        }
        NSString *fromFuncId = [SJArgumentParser getStringFromArgs:payload key:@"fromFuncId" value:@""];
        if (fromFuncId && fromFuncId.length > 0) {
            _fromFuncId = fromFuncId;
        }
    }
    return self;
}

#pragma mark - url

- (NSString * _Nonnull)urlHeadPart {
    if (_urlHeadPart == nil) {
        _urlHeadPart = self.url;
        if ([_urlHeadPart containsString:@"?"]) {
            NSRange range = [_urlHeadPart rangeOfString:@"?"];
            _urlHeadPart = [_urlHeadPart substringToIndex:range.location];
        }
    }
    return _urlHeadPart;
}

- (NSString * _Nonnull)urlHostPath {
    if (_urlHostPath == nil) {
        NSURLComponents *components = [[NSURLComponents alloc] initWithString:self.url];
        _urlHostPath = [NSString stringWithFormat:@"%@%@", components.host ?: @"", components.path ?: @""];
    }
    return _urlHostPath;
}

- (NSDictionary * _Nonnull)urlQuery {
    if (_urlQuery == nil) {
        NSMutableDictionary *dict = [NSMutableDictionary dictionary];
        
        NSURLComponents *components = [[NSURLComponents alloc] initWithString:self.url];
        NSArray<NSURLQueryItem *> *queryItems = components.queryItems;
        for (NSURLQueryItem *queryItem in queryItems) {
            // NSString *name = [queryItem.name stringByRemovingPercentEncoding];
            // NSString *value = [queryItem.value stringByRemovingPercentEncoding];
            dict[queryItem.name] = queryItem.value ?: @"";
        }
        
        _urlQuery = dict;
    }
    return _urlQuery;
}

- (NSDictionary * _Nonnull)allQuery {
    if (_allQuery == nil) {
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:self.urlQuery];
        [dict addEntriesFromDictionary:self.body];
        
        _allQuery = dict;
    }
    return _allQuery;
}

#pragma mark - description

- (NSString *)description {
    NSMutableString *str = [[NSMutableString alloc] init];
    // url
    [str appendFormat:@"%@ ", self.url];
    
    // body
    if (self.body && self.body.count > 0) {
        [str appendFormat:@", %@=%@", @"body", [SJJsonHelper toJsonString:self.body]];
    }
    
    // options
    if (self.options) {
        [str appendFormat:@", %@=%@", @"openStyle", [SJPageRouteOptions fromOpenStyle:self.options.openStyle]];
    }
    
    // fromPageId
    if (self.fromPageId && self.fromPageId.length > 0) {
        [str appendFormat:@", %@=%@", @"fromPageId", self.fromPageId];
    }

    // fromFuncId
    if (self.fromFuncId && self.fromFuncId.length > 0) {
        [str appendFormat:@", %@=%@", @"fromFuncId", self.fromFuncId];
    }

    return str;
}

#pragma mark - to Json

- (NSDictionary * _Nonnull)toMap {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    dict[@"url"] = self.url;
    dict[@"body"] = self.body;
    dict[@"options"] = [self.options toMap];
    dict[@"fromPageId"] = self.fromPageId ?: @"";
    dict[@"fromFuncId"] = self.fromFuncId ?: @"";
    return dict;
}

#pragma mark - all query

- (NSObject * _Nullable)queryObjectForKey:(NSString * _Nonnull)key {
    return [self.allQuery objectForKey:key];
}

- (NSString * _Nullable)queryStringForKey:(NSString * _Nonnull)key {
    return [SJArgumentParser getStringFromArgs:self.allQuery key:key];
}

- (NSString * _Nonnull)queryStringForKey:(NSString * _Nonnull)key value:(NSString * _Nonnull)value {
    return [SJArgumentParser getStringFromArgs:self.allQuery key:key value:value];
}

- (BOOL)queryBoolForKey:(NSString * _Nonnull)key value:(BOOL)value {
    return [SJArgumentParser getBooleanFromArgs:self.allQuery key:key value:value];
}

- (NSInteger)queryIntForKey:(NSString * _Nonnull)key value:(NSInteger)value {
    return [SJArgumentParser getIntegerFromArgs:self.allQuery key:key value:value];
}

- (double)queryFloatForKey:(NSString * _Nonnull)key value:(double)value {
    return [SJArgumentParser getFloatFromArgs:self.allQuery key:key value:value];
}

- (NSDictionary * _Nullable)queryMapForKey:(NSString * _Nonnull)key {
    return [SJArgumentParser getDictionaryFromArgs:self.allQuery key:key];
}

- (NSArray * _Nullable)queryListForKey:(NSString * _Nonnull)key {
    return [SJArgumentParser getArrayFromArgs:self.allQuery key:key];
}

#pragma mark - 是否是：Flutter

- (BOOL)isFlutter {
    if ([self.url hasPrefix:[NSString stringWithFormat:@"%@://flutter/", [SJPageManager shared].scheme]]) {
        return YES;
    }
    return NO;
}

#pragma mark - 是否是：Native

- (BOOL)isNative {
    if ([self.url hasPrefix:[NSString stringWithFormat:@"%@://native/", [SJPageManager shared].scheme]]) {
        return YES;
    }
    return NO;
}

#pragma mark - 是否是：Web

- (BOOL)isWeb {
    if ([self.url hasPrefix:@"http"]) {
        return YES;
    }
    return NO;
}

@end
