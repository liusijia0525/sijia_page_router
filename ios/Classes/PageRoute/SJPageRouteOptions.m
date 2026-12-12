//
//  SJPageRouteOptions.m
//  sijia_page_router
//
//  Created by Sijia on 2022/10/11.
//

#import "SJPageRouteOptions.h"
#import <sijia_base_kit/SJArgumentParser.h>
#import <sijia_base_kit/SJJsonHelper.h>

@implementation SJPageRouteOptions

#pragma mark - SJOpenStyle

+ (NSString * _Nullable)fromOpenStyle:(SJOpenStyle)openStyle {
    switch (openStyle) {
      case SJOpenStylePush:
        return @"Push";
      case SJOpenStylePresent:
        return @"Present";
      case SJOpenStylePresentFullScreen:
        return @"PresentFullScreen";
      case SJOpenStyleDialog:
        return @"Dialog";
      default:
        return nil;
    }
}

+ (SJOpenStyle)toOpenStyle:(NSString * _Nullable)str {
    if ([@"Push" isEqualToString:str]) {
        return SJOpenStylePush;
    } else if ([@"Present" isEqualToString:str]) {
        return SJOpenStylePresent;
    } else if ([@"PresentFullScreen" isEqualToString:str]) {
        return SJOpenStylePresentFullScreen;
    } else if ([@"Dialog" isEqualToString:str]) {
        return SJOpenStyleDialog;
    }
    return SJOpenStylePush;
}

#pragma mark - init

- (id)init {
    self = [super init];
    if (self) {
        _openStyle = SJOpenStylePush;
        _pageBgClear = NO;
        _pageBgColor = @"";
        _darkStatusBar = YES;
        _hideStatusBar = NO;
        _hideBottomBar = YES;
        _hasOpenAnimation = YES;
    }
    return self;
}

#pragma mark -

- (void)fromMap:(NSDictionary * _Nullable)dict {
    if ([dict isKindOfClass:[NSDictionary class]]) {
        self.openStyle = [SJPageRouteOptions toOpenStyle:dict[@"openStyle"]];
        self.pageBgClear = [SJArgumentParser getBooleanFromArgs:dict key:@"pageBgClear" value:NO];
        self.pageBgColor = [SJArgumentParser getStringFromArgs:dict key:@"pageBgColor" value:@""];
        self.darkStatusBar = [SJArgumentParser getBooleanFromArgs:dict key:@"darkStatusBar" value:YES];
        self.hideStatusBar = [SJArgumentParser getBooleanFromArgs:dict key:@"hideStatusBar" value:NO];
        self.hideBottomBar = [SJArgumentParser getBooleanFromArgs:dict key:@"hideBottomBar" value:YES];
        self.hasOpenAnimation = [SJArgumentParser getBooleanFromArgs:dict key:@"hasOpenAnimation" value:YES];
    }
}

- (NSDictionary * _Nonnull)toMap {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    dict[@"openStyle"] = [SJPageRouteOptions fromOpenStyle:self.openStyle];
    dict[@"pageBgClear"] = @(self.pageBgClear);
    dict[@"pageBgColor"] = self.pageBgColor;
    dict[@"darkStatusBar"] = @(self.darkStatusBar);
    dict[@"hideStatusBar"] = @(self.hideStatusBar);
    dict[@"hideBottomBar"] = @(self.hideBottomBar);
    dict[@"hasOpenAnimation"] = @(self.hasOpenAnimation);
    return dict;
}

@end
