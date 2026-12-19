#import <UIKit/UIKit.h>

@interface CKClockView : UIView

@property (nonatomic, assign) double remainingSeconds;
@property (nonatomic, assign, getter=isActive) BOOL active;
@property (nonatomic, assign) BOOL compactMode;

- (void)applyTheme;

@end
