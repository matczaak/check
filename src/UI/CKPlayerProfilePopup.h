#import <UIKit/UIKit.h>

@interface CKPlayerProfilePopup : UIView

/// Presents an anchored profile popup coming directly from anchorView inside containerView.
/// Tapping anywhere outside the popup dismisses it immediately.
+ (instancetype)showForUsername:(NSString *)username
                          title:(NSString *)title
                       flagCode:(NSString *)flagCode
                       fromView:(UIView *)anchorView
                    inContainer:(UIView *)containerView;

/// Dismisses any active popup inside containerView (safe to call from viewWillDisappear:).
+ (void)dismissInContainer:(UIView *)containerView;

- (void)dismissAnimated:(BOOL)animated;

@end
