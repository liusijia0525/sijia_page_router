#import "SJTrackpadBackGesture.h"

static const CGFloat SJBackGestureMinimumDistance = 60.0;
static const CGFloat SJBackGestureDirectionRatio = 1.5;

@interface SJTrackpadBackGesture ()

@property (nonatomic, weak) NSView *view;
@property (nonatomic, copy) BOOL (^canPop)(void);
@property (nonatomic, copy) dispatch_block_t pop;
@property (nonatomic, strong) id localEventMonitor;
@property (nonatomic) BOOL tracking;
@property (nonatomic) CGFloat backDistance;
@property (nonatomic) CGFloat verticalDistance;

@end

@implementation SJTrackpadBackGesture

- (instancetype)initWithView:(NSView *)view
                      canPop:(BOOL (^)(void))canPop
                         pop:(dispatch_block_t)pop {
    self = [super init];
    if (self) {
        _view = view;
        _canPop = [canPop copy];
        _pop = [pop copy];
        _enabled = NO;
        __weak typeof(self) weakSelf = self;
        _localEventMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskScrollWheel handler:^NSEvent *(NSEvent *event) {
            if (weakSelf.enabled) {
                [weakSelf handleScrollEvent:event];
            }
            return event;
        }];
    }
    return self;
}

- (void)dealloc {
    if (_localEventMonitor) {
        [NSEvent removeMonitor:_localEventMonitor];
    }
}

- (void)handleScrollEvent:(NSEvent *)event {
    NSWindow *window = self.view.window;
    if (!window.isKeyWindow || window.attachedSheet) {
        self.tracking = NO;
        return;
    }
    if (event.window != window || !event.hasPreciseScrollingDeltas || event.momentumPhase != NSEventPhaseNone) {
        return;
    }

    NSEventPhase phase = event.phase;
    if (phase == NSEventPhaseBegan) {
        self.tracking = self.canPop();
        self.backDistance = 0;
        self.verticalDistance = 0;
    } else if (phase == NSEventPhaseCancelled) {
        self.tracking = NO;
        return;
    } else if (phase != NSEventPhaseChanged && phase != NSEventPhaseEnded) {
        return;
    }

    if (!self.tracking) {
        return;
    }

    // 还原手指移动方向，使自然滚动开关不改变返回方向。
    CGFloat movement = event.isDirectionInvertedFromDevice ? event.scrollingDeltaX : -event.scrollingDeltaX;
    self.backDistance += movement;
    self.verticalDistance += fabs(event.scrollingDeltaY);
    if (phase != NSEventPhaseEnded) {
        return;
    }

    self.tracking = NO;
    if (self.backDistance < SJBackGestureMinimumDistance ||
        self.backDistance <= SJBackGestureDirectionRatio * self.verticalDistance) {
        return;
    }

    // 让 AppKit 和 Flutter 先处理结束事件，再执行返回。
    __weak typeof(self) weakSelf = self;
    __weak NSWindow *gestureWindow = window;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) gesture = weakSelf;
        NSWindow *originalWindow = gestureWindow;
        if (gesture && originalWindow.isKeyWindow && !originalWindow.attachedSheet &&
            gesture.view.window == originalWindow && gesture.canPop()) {
            gesture.pop();
        }
    });
}

@end
