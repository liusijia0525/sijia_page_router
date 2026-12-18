#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJTrackpadBackGesture : NSObject

@property (nonatomic, assign) BOOL enabled;

- (instancetype)initWithView:(NSView *)view
                      canPop:(BOOL (^)(void))canPop
                         pop:(dispatch_block_t)pop;

@end

NS_ASSUME_NONNULL_END
