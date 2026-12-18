//
//  SJNativeViewController.m
//  sijia_page_router
//
//  Created by Sijia on 2024/4/11.
//

#import "SJNativeViewController.h"
#import "SJPageManager.h"
#import "SJPageRouteLog.h"

static NSString * const TAG = @"PageRouter";
static NSString * const TAG1 = @"SJNativeViewController";

@interface SJNativeViewController ()

// 页面标识
@property (nonatomic, copy) NSString *pageId;
// 页面信息
@property (nonatomic, strong) SJPageRouteRequest *pageRouteRequest;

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

#pragma mark - UIViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
    // 背景
    self.view.backgroundColor = [UIColor whiteColor];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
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
    UINavigationController *navigationController = self.navigationController;
    if (navigationController == nil || navigationController.topViewController == self) {
        [self _close:animated];
    } else {
        NSMutableArray *vcs = navigationController.viewControllers.mutableCopy;
        [vcs removeObjectIdenticalTo:self];
        [navigationController setViewControllers:vcs animated:NO];
    }
}

- (void)_close:(BOOL)animated {
    if (self.navigationController) {
        if (self.navigationController.viewControllers.count > 1) {
            [self.navigationController popViewControllerAnimated:animated];
        } else {
            [self.navigationController dismissViewControllerAnimated:animated completion:nil];
        }
    } else {
        [self dismissViewControllerAnimated:animated completion:nil];
    }
}

@end
