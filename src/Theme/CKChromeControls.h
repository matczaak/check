#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, CKButtonStyle) {
    CKButtonStyleBrass = 0,
    CKButtonStyleWalnut = 1,
    CKButtonStyleCrimson = 2
};

@interface CKBrassButton : UIButton
@property (nonatomic, assign) CKButtonStyle brassStyle;
+ (instancetype)buttonWithTitle:(NSString *)title style:(CKButtonStyle)style;
@end

@interface CKLeatherPanel : UIView
@property (nonatomic, assign) BOOL stitchedBorder;
- (void)applyTheme;
@end

@interface CKRecessedWellView : UIView
@property (nonatomic, assign) CGFloat cornerRadius;
- (void)applyTheme;
@end

@interface CKTaperedDividerView : UIView
@end

@interface CKPopoverBackgroundView : UIPopoverBackgroundView
@end

@interface CKNavHeaderBar : UIView
@property (nonatomic, strong, readonly) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *leftButton;
@property (nonatomic, strong) UIButton *rightButton;
- (void)setTitle:(NSString *)title;
- (void)applyTheme;
@end

@interface CKAlert : NSObject
+ (void)showAlertWithTitle:(NSString *)title
                   message:(NSString *)message
               cancelTitle:(NSString *)cancelTitle
              confirmTitle:(NSString *)confirmTitle
                completion:(void (^)(BOOL confirmed))completion;

+ (void)showTextInputWithTitle:(NSString *)title
                       message:(NSString *)message
                   placeholder:(NSString *)placeholder
                   cancelTitle:(NSString *)cancelTitle
                  confirmTitle:(NSString *)confirmTitle
                    completion:(void (^)(BOOL confirmed, NSString *text))completion;

+ (void)showActionSheetWithTitle:(NSString *)title
                          inView:(UIView *)view
                     cancelTitle:(NSString *)cancelTitle
                destructiveTitle:(NSString *)destructiveTitle
                    otherTitles:(NSArray *)otherTitles
                      completion:(void (^)(NSInteger buttonIndex, BOOL isCancel, BOOL isDestructive))completion;
@end
