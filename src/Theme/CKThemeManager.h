#import <UIKit/UIKit.h>

#define CKL(key) NSLocalizedString((key), nil)

extern NSString * const CKThemeDidChangeNotification;

typedef NS_ENUM(NSInteger, CKSkinType) {
    CKSkinWalnutParlor = 0,
    CKSkinObsidianClub = 1,
    CKSkinIvoryStudy = 2,
    CKSkinLichessMatte = 3,
    CKSkinLichessLight = 4,
    CKSkinBordeauxVelvet = 5,
    CKSkinRoyalNavy = 6,
    CKSkinEmeraldLibrary = 7,
    CKSkinSakuraPaper = 8
};

typedef NS_ENUM(NSInteger, CKMoveInputMode) {
    CKMoveInputBoth = 0,
    CKMoveInputDrag = 1,
    CKMoveInputTap = 2
};

typedef NS_ENUM(NSInteger, CKCoordMode) {
    CKCoordInside = 0,
    CKCoordOutside = 1,
    CKCoordOff = 2
};

@interface CKThemeManager : NSObject

+ (instancetype)sharedManager;

// Appearance
@property (nonatomic, assign) CKSkinType skin;
@property (nonatomic, copy) NSString *boardName;    // wood2, wood4, maple, marble, leather, green, blue, ...
@property (nonatomic, copy) NSString *pieceSet;     // cburnett, merida, chessnut, alpha, maestro, staunty, pixel, blindfold
@property (nonatomic, copy) NSString *soundPack;    // classic_wood, sfx, piano, silent

// Gameplay Preferences
@property (nonatomic, assign) CKMoveInputMode moveInputMode;
@property (nonatomic, assign) NSTimeInterval animationDuration; // 0.0, 0.12, 0.16, 0.25
@property (nonatomic, assign) CKCoordMode coordinateMode;
@property (nonatomic, assign) BOOL autoQueen;
@property (nonatomic, assign) BOOL confirmMove;
@property (nonatomic, assign) BOOL enablePremoves;
@property (nonatomic, assign) BOOL showLegalMoves;
@property (nonatomic, assign) BOOL showLastMove;
@property (nonatomic, assign) BOOL highlightCheck;
@property (nonatomic, assign) BOOL showMaterial;
@property (nonatomic, assign) BOOL leftHandedIPad;

// Semantic Colors for current skin
- (BOOL)isLightSkin;
- (BOOL)isAccentTextLight;
- (UIColor *)backgroundColor;
- (UIColor *)railColor;
- (UIColor *)cardColor;
- (UIColor *)cardBorderColor;
- (UIColor *)notationPaperColor;
- (UIColor *)notationAltRowColor;
- (UIColor *)notationTextColor;
- (UIColor *)primaryTextColor;
- (UIColor *)secondaryTextColor;
- (UIColor *)accentColor;
- (UIColor *)accentDarkColor;
- (UIColor *)accentTextColor;
- (UIColor *)clockActiveBorderColor;
- (UIColor *)clockLowTimeColor;
- (UIColor *)boardFrameColor;
- (UIColor *)separatorColor;
- (UIColor *)selectedCellBackgroundColor;
- (UIColor *)sectionHeaderTextColor;

// Textures & Assets
- (UIImage *)backgroundTileImage;
- (UIImage *)cardTileImage;
- (UIColor *)backgroundPatternColor;
- (UIColor *)cardPatternColor;
- (UIImage *)navBarBackgroundImage;
- (UIImage *)tabBarBackgroundImage;
- (UIImage *)boardImage;
- (UIImage *)boardImageForName:(NSString *)name;
- (UIImage *)pieceImageForCode:(NSString *)code; // e.g. @"wK", @"bP"
- (UIImage *)pieceImageForCode:(NSString *)code set:(NSString *)pieceSet;
- (UIImage *)uiIconNamed:(NSString *)name;
- (UIImage *)flagImageForCountryCode:(NSString *)rawCode;

// Catalogs & Display Names
+ (NSArray *)allSkinNames;
+ (NSArray *)allBoardIds;
+ (NSArray *)allBoardDisplayNames;
+ (NSArray *)allPieceSets;
+ (NSArray *)allPieceSetDisplayNames;
+ (NSArray *)allSoundPacks;
+ (NSArray *)allSoundPackDisplayNames;
+ (NSString *)displayNameForBoard:(NSString *)boardId;
+ (NSString *)displayNameForPieceSet:(NSString *)pieceId;
+ (NSString *)displayNameForSoundPack:(NSString *)soundId;
+ (NSString *)displayNameForPuzzleTheme:(NSString *)themeId;
+ (NSString *)displayNameForTVChannel:(NSString *)channelId;

- (void)applyGlobalAppearance;
- (void)notifyThemeChanged;

@end
