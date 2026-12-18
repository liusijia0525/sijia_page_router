//
//  SJNativeViewController.m
//  sijia_page_router
//
//  Created by Sijia on 2024/4/11.
//

#import "SJNativeViewController.h"
#import "SJPageManager.h"
#import <sijia_base_kit/SJMainThread.h>
#import "SJPageRouteLog.h"
#import "SJTrackpadBackGesture.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJNativeViewController";

@interface SJNativeViewController ()

// 页面标识
@property (nonatomic, copy) NSString *pageId;
// 页面信息
@property (nonatomic, strong) SJPageRouteRequest *pageRouteRequest;
// 触控板滑动返回
@property (nonatomic, strong) SJTrackpadBackGesture *trackpadBackGesture;

@end

@implementation SJNativeViewController

#pragma mark - init

- (void)dealloc {
    [SJPageRouteLog logI:[NSString stringWithFormat:@"dealloc:: %@, %@", NSStringFromClass([self class]), [self getPageId]] extra:nil tag:TAG tag1:TAG1 tag2:@"" tag3:@""];
    
    // Page Manager
    [[SJPageManager shared] removePage:self];
}

#pragma mark - init

- (instancetype _Nonnull)initWithPageId:(NSString * _Nonnull)pageId
                       pageRouteRequest:(SJPageRouteRequest * _Nonnull)pageRouteRequest {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        [self setPageId:pageId];
        [self setPageRouteRequest:pageRouteRequest];
        
        // 页面管理
        [[SJPageManager shared] addPage:self];
    }
    return self;
}

#pragma mark - NSViewController

- (void)viewDidLoad {
    [super viewDidLoad];
}

- (void)viewWillAppear {
    [super viewWillAppear];
}

- (void)viewDidAppear {
    [super viewDidAppear];
    if (!self.trackpadBackGesture) {
        __weak typeof(self) weakSelf = self;
        self.trackpadBackGesture = [[SJTrackpadBackGesture alloc] initWithView:self.view canPop:^BOOL {
            return [weakSelf canPop];
        } pop:^{
            [weakSelf pop];
        }];
    }
}

- (void)viewWillDisappear {
    [super viewWillDisappear];
}

- (void)viewDidDisappear {
    [super viewDidDisappear];
    self.trackpadBackGesture = nil;
}

#pragma mark - Trackpad Back

- (BOOL)canPop {
    NSWindow *window = self.isViewLoaded ? self.view.window : nil;
    return window.contentViewController == self && (window.styleMask & NSWindowStyleMaskClosable) != 0 &&
    self.pageRouteRequest.fromPageId.length > 0;
}

- (void)pop {
    if ([self canPop] && self.view.window.isKeyWindow) {
        [self close:YES];
    }
}

#pragma mark - PageId

- (NSString *)getPageId {
    if (_pageId == nil) {
        _pageId = [[NSUUID UUID] UUIDString];
    }
    return _pageId;
}

- (void)setPageId:(NSString *)pageId {
    // 固定页面标识，避免外部可变字符串修改页面身份。
    _pageId = [pageId copy];
}

#pragma mark - PageRouteRequest

- (SJPageRouteRequest *)getPageRouteRequest {
    return _pageRouteRequest;
}

- (void)setPageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    _pageRouteRequest = pageRouteRequest;
}

#pragma mark - 收到返回数据

- (void)onResultWithName:(NSString *)name info:(NSDictionary *)info pageRouteRequest:(SJPageRouteRequest *)pageRouteRequest {
    
}

#pragma mark - 关闭页面

- (void)close:(BOOL)animated {
    [SJMainThread run:^{
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
            if (!animated) {
                context.duration = 0;
            }
            [self closeViewController];
        } completionHandler:nil];
    }];
}

- (void)closeViewController {
    NSView *view = self.isViewLoaded ? self.view : nil;
    NSViewController *parent = self.parentViewController;
    if (parent) {
        // 标准容器通过自己的移除接口更新 tab/split item，保留其余页面与窗口。
        NSUInteger index = [parent.childViewControllers indexOfObjectIdenticalTo:self];
        if (index != NSNotFound) {
            if (![parent isKindOfClass:[NSTabViewController class]] && ![parent isKindOfClass:[NSSplitViewController class]]) {
                [view removeFromSuperview];
            }
            [parent removeChildViewControllerAtIndex:index];
        }
    } else if (self.presentingViewController) {
        [self dismissController:self];
    } else {
        NSWindow *window = view.window;
        // 仅关闭本页面独占的根窗口，不关闭承载其他子页面的宿主窗口。
        if (window.contentViewController == self && self.childViewControllers.count == 0) {
            [window performClose:self];
        }
    }
}

@end
