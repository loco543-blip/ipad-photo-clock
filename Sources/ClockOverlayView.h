#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface ClockOverlayView : UIView

- (void)applySettings;
- (void)startUpdating;
- (void)stopUpdating;

@end

NS_ASSUME_NONNULL_END
