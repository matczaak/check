#import <UIKit/UIKit.h>

@interface CKWeakTimerTarget : NSObject
@property (nonatomic, weak) id target;
@property (nonatomic, assign) SEL selector;
+ (NSTimer *)scheduledTimerWithTimeInterval:(NSTimeInterval)interval target:(id)target selector:(SEL)selector repeats:(BOOL)repeats;
+ (NSTimer *)timerWithTimeInterval:(NSTimeInterval)interval target:(id)target selector:(SEL)selector repeats:(BOOL)repeats;
@end

typedef NS_ENUM(NSInteger, CKAppTab) {
    CKAppTabPlay = 0,
    CKAppTabPuzzles = 1,
    CKAppTabLearn = 2,
    CKAppTabWatch = 3,
    CKAppTabClub = 4,
    CKAppTabAtelier = 5
};

@interface CKRootContainerVC : UITabBarController

+ (instancetype)sharedRoot;

@property (nonatomic, assign) CKAppTab selectedTab;
@property (nonatomic, strong, readonly) UIViewController *activeGameVC;

- (void)selectTab:(CKAppTab)tab;
- (void)presentGameViewController:(UIViewController *)gameVC;
- (void)dismissGameViewController;
- (BOOL)isPresentingGameWithId:(NSString *)gameId;
- (void)dismissGameWithId:(NSString *)gameId;
- (void)showAtelier;
- (void)presentAnalysisWithPGN:(NSString *)pgn;

// Register tab view controllers
- (void)setViewController:(UIViewController *)vc forTab:(CKAppTab)tab;

@end
