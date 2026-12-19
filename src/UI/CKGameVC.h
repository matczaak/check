#import <UIKit/UIKit.h>
#import "CKBoardView.h"
#import "CKClockView.h"
#import "CKChessBridge.h"

typedef NS_ENUM(NSInteger, CKGameMode) {
    CKGameModePassAndPlay = 0,
    CKGameModeLocalStockfish = 1,
    CKGameModeOnlineLive = 2
};

@interface CKGameVC : UIViewController

@property (nonatomic, assign) CKGameMode gameMode;
@property (nonatomic, assign) NSInteger playerColor; // 0 = White, 1 = Black (-1 for Pass&Play)
@property (nonatomic, assign) NSInteger stockfishElo;
@property (nonatomic, assign) BOOL tabletopRotateBlack;
@property (nonatomic, copy) NSString *onlineGameId;
@property (nonatomic, copy) NSString *whiteName;
@property (nonatomic, copy) NSString *blackName;
@property (nonatomic, assign) NSInteger whiteRating;
@property (nonatomic, assign) NSInteger blackRating;
@property (nonatomic, assign) double initialSeconds;
@property (nonatomic, assign) double incrementSeconds;
@property (nonatomic, assign) BOOL isChess960;
@property (nonatomic, copy) NSString *initialFEN;

// Start a fresh offline game
+ (instancetype)passAndPlayGameWithTime:(double)seconds increment:(double)inc tabletopFlip:(BOOL)tabletopFlip;
+ (instancetype)stockfishGameWithColor:(NSInteger)playerColor elo:(NSInteger)elo time:(double)seconds increment:(double)inc;

// Pause / resume local offline games
+ (BOOL)hasSavedLocalGame;
+ (instancetype)resumeSavedLocalGame;
+ (void)clearSavedLocalGame;
- (void)saveLocalGameState;

// Online hooks (used in M3)
- (void)applyOnlineGameFull:(NSDictionary *)fullDict;
- (void)applyOnlineGameState:(NSDictionary *)stateDict;
- (void)appendOnlineChatLine:(NSDictionary *)chatDict;

// App lifecycle clock sync
- (void)pauseClockForBackground;
- (void)resumeClockFromBackground;

@end
