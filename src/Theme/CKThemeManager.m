#import "CKThemeManager.h"

NSString * const CKThemeDidChangeNotification = @"CKThemeDidChangeNotification";

static inline UIColor *CKHex(uint32_t rgb, CGFloat alpha) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:alpha];
}

@interface CKThemeManager ()
@property (nonatomic, strong) NSCache *pieceCache;
@property (nonatomic, strong) NSCache *boardCache;
@property (nonatomic, strong) NSCache *chromeCache;
@end

@implementation CKThemeManager

+ (instancetype)sharedManager {
    static CKThemeManager *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKThemeManager alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _pieceCache = [[NSCache alloc] init];
        _boardCache = [[NSCache alloc] init];
        _boardCache.countLimit = 4;
        _chromeCache = [[NSCache alloc] init];
        [self loadDefaults];
    }
    return self;
}

- (void)loadDefaults {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSDictionary *reg = @{
        @"ck_skin": @(CKSkinWalnutParlor),
        @"ck_board": @"wood2",
        @"ck_pieces": @"cburnett",
        @"ck_sound": @"standard",
        @"ck_move_input": @(CKMoveInputBoth),
        @"ck_anim_dur": @(0.16),
        @"ck_coord": @(CKCoordInside),
        @"ck_auto_queen": @NO,
        @"ck_confirm_move": @NO,
        @"ck_premoves": @YES,
        @"ck_legal_moves": @YES,
        @"ck_last_move": @YES,
        @"ck_highlight_check": @YES,
        @"ck_show_material": @YES,
        @"ck_left_handed": @NO
    };
    [ud registerDefaults:reg];

    _skin = (CKSkinType)[ud integerForKey:@"ck_skin"];
    if (_skin < CKSkinWalnutParlor || _skin > CKSkinSakuraPaper) {
        _skin = CKSkinWalnutParlor;
    }
    _boardName = [ud stringForKey:@"ck_board"];
    if (!_boardName.length || [_boardName isEqualToString:@"newspaper"]) {
        _boardName = @"wood2";
    }
    _pieceSet = [ud stringForKey:@"ck_pieces"];
    _soundPack = [ud stringForKey:@"ck_sound"];
    if (!_soundPack.length || [_soundPack isEqualToString:@"classic_wood"]) {
        _soundPack = @"standard";
        [ud setObject:_soundPack forKey:@"ck_sound"];
    }
    _moveInputMode = (CKMoveInputMode)[ud integerForKey:@"ck_move_input"];
    _animationDuration = [ud doubleForKey:@"ck_anim_dur"];
    _coordinateMode = (CKCoordMode)[ud integerForKey:@"ck_coord"];
    _autoQueen = [ud boolForKey:@"ck_auto_queen"];
    _confirmMove = [ud boolForKey:@"ck_confirm_move"];
    _enablePremoves = [ud boolForKey:@"ck_premoves"];
    _showLegalMoves = [ud boolForKey:@"ck_legal_moves"];
    _showLastMove = [ud boolForKey:@"ck_last_move"];
    _highlightCheck = [ud boolForKey:@"ck_highlight_check"];
    _showMaterial = [ud boolForKey:@"ck_show_material"];
    _leftHandedIPad = [ud boolForKey:@"ck_left_handed"];
}

- (void)notifyThemeChanged {
    [self applyGlobalAppearance];
    [[NSNotificationCenter defaultCenter] postNotificationName:CKThemeDidChangeNotification object:self];
}

- (void)notifyPreferenceChanged {
    [[NSNotificationCenter defaultCenter] postNotificationName:CKThemeDidChangeNotification object:self];
}

- (void)setSkin:(CKSkinType)skin {
    _skin = skin;
    [[NSUserDefaults standardUserDefaults] setInteger:skin forKey:@"ck_skin"];
    [self notifyThemeChanged];
}

- (void)setBoardName:(NSString *)boardName {
    if ([_boardName isEqualToString:boardName]) return;
    _boardName = [boardName copy];
    [[NSUserDefaults standardUserDefaults] setObject:_boardName forKey:@"ck_board"];
    [self notifyPreferenceChanged];
}

- (void)setPieceSet:(NSString *)pieceSet {
    _pieceSet = [pieceSet copy];
    [_pieceCache removeAllObjects];
    [[NSUserDefaults standardUserDefaults] setObject:_pieceSet forKey:@"ck_pieces"];
    [self notifyPreferenceChanged];
}

- (void)setSoundPack:(NSString *)soundPack {
    _soundPack = [soundPack copy];
    [[NSUserDefaults standardUserDefaults] setObject:_soundPack forKey:@"ck_sound"];
    [self notifyPreferenceChanged];
}

- (void)setMoveInputMode:(CKMoveInputMode)moveInputMode {
    _moveInputMode = moveInputMode;
    [[NSUserDefaults standardUserDefaults] setInteger:moveInputMode forKey:@"ck_move_input"];
    [self notifyPreferenceChanged];
}

- (void)setAnimationDuration:(NSTimeInterval)animationDuration {
    _animationDuration = animationDuration;
    [[NSUserDefaults standardUserDefaults] setDouble:animationDuration forKey:@"ck_anim_dur"];
    [self notifyPreferenceChanged];
}

- (void)setCoordinateMode:(CKCoordMode)coordinateMode {
    _coordinateMode = coordinateMode;
    [[NSUserDefaults standardUserDefaults] setInteger:coordinateMode forKey:@"ck_coord"];
    [self notifyPreferenceChanged];
}

- (void)setAutoQueen:(BOOL)autoQueen {
    _autoQueen = autoQueen;
    [[NSUserDefaults standardUserDefaults] setBool:autoQueen forKey:@"ck_auto_queen"];
    [self notifyPreferenceChanged];
}

- (void)setConfirmMove:(BOOL)confirmMove {
    _confirmMove = confirmMove;
    [[NSUserDefaults standardUserDefaults] setBool:confirmMove forKey:@"ck_confirm_move"];
    [self notifyPreferenceChanged];
}

- (void)setEnablePremoves:(BOOL)enablePremoves {
    _enablePremoves = enablePremoves;
    [[NSUserDefaults standardUserDefaults] setBool:enablePremoves forKey:@"ck_premoves"];
    [self notifyPreferenceChanged];
}

- (void)setShowLegalMoves:(BOOL)showLegalMoves {
    _showLegalMoves = showLegalMoves;
    [[NSUserDefaults standardUserDefaults] setBool:showLegalMoves forKey:@"ck_legal_moves"];
    [self notifyPreferenceChanged];
}

- (void)setShowLastMove:(BOOL)showLastMove {
    _showLastMove = showLastMove;
    [[NSUserDefaults standardUserDefaults] setBool:showLastMove forKey:@"ck_last_move"];
    [self notifyPreferenceChanged];
}

- (void)setHighlightCheck:(BOOL)highlightCheck {
    _highlightCheck = highlightCheck;
    [[NSUserDefaults standardUserDefaults] setBool:highlightCheck forKey:@"ck_highlight_check"];
    [self notifyPreferenceChanged];
}

- (void)setShowMaterial:(BOOL)showMaterial {
    _showMaterial = showMaterial;
    [[NSUserDefaults standardUserDefaults] setBool:showMaterial forKey:@"ck_show_material"];
    [self notifyPreferenceChanged];
}

- (void)setLeftHandedIPad:(BOOL)leftHandedIPad {
    _leftHandedIPad = leftHandedIPad;
    [[NSUserDefaults standardUserDefaults] setBool:leftHandedIPad forKey:@"ck_left_handed"];
    [self notifyPreferenceChanged];
}

#pragma mark - Colors

- (BOOL)isLightSkin {
    return (self.skin == CKSkinIvoryStudy ||
            self.skin == CKSkinLichessLight ||
            self.skin == CKSkinSakuraPaper);
}

- (BOOL)isAccentTextLight {
    switch (self.skin) {
        case CKSkinObsidianClub:
        case CKSkinIvoryStudy:
        case CKSkinLichessLight:
        case CKSkinSakuraPaper:
            return YES;
        default:
            return NO;
    }
}

- (UIColor *)backgroundColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x1A1D21, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xF3EFE6, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x161512, 1.0);
        case CKSkinLichessLight:   return CKHex(0xEDECEA, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x230F14, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x0E1A2B, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x112119, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xF6EDF0, 1.0);
        default:                   return CKHex(0x231710, 1.0);
    }
}

- (UIColor *)railColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x14171A, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xE5DEC9, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x11100E, 1.0);
        case CKSkinLichessLight:   return CKHex(0xE2DFDC, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x18090D, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x09111D, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x0B1711, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xEADCE1, 1.0);
        default:                   return CKHex(0x170E09, 1.0);
    }
}

- (UIColor *)cardColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x24282E, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xFFFFFF, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x262421, 1.0);
        case CKSkinLichessLight:   return CKHex(0xFFFFFF, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x32161E, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x17273E, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x1A3125, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xFFFFFF, 1.0);
        default:                   return CKHex(0x2E1F17, 1.0);
    }
}

- (UIColor *)cardBorderColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x363C45, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xCBB594, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x383531, 1.0);
        case CKSkinLichessLight:   return CKHex(0xD0CCC6, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x522532, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x2A4060, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x2C4F3C, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xD8BCC5, 1.0);
        default:                   return CKHex(0x473225, 1.0);
    }
}

- (UIColor *)notationPaperColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x1E2227, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xFAF7F0, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x201E1B, 1.0);
        case CKSkinLichessLight:   return CKHex(0xF7F6F4, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x291117, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x121F33, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x14281E, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xFDF9FA, 1.0);
        default:                   return CKHex(0xF4ECE0, 1.0);
    }
}

- (UIColor *)notationAltRowColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x242930, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xEFE9DC, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x282522, 1.0);
        case CKSkinLichessLight:   return CKHex(0xECEAE6, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x34171F, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x1A2B45, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x1C3629, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xF3E6EA, 1.0);
        default:                   return CKHex(0xEBE0CF, 1.0);
    }
}

- (UIColor *)notationTextColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0xDCE1E8, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0x261A12, 1.0);
        case CKSkinLichessMatte:   return CKHex(0xBABABA, 1.0);
        case CKSkinLichessLight:   return CKHex(0x363636, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0xF2E5E7, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0xE2EAF5, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0xE3EFE8, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0x351D24, 1.0);
        default:                   return CKHex(0x261A12, 1.0);
    }
}

- (UIColor *)primaryTextColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0xEFE6D8, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0x261A12, 1.0);
        case CKSkinLichessMatte:   return CKHex(0xE8E0D4, 1.0);
        case CKSkinLichessLight:   return CKHex(0x363636, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0xF7ECEE, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0xEEF3FA, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0xEDF5EF, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0x361B23, 1.0);
        default:                   return CKHex(0xF5EDE0, 1.0);
    }
}

- (UIColor *)secondaryTextColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x9BA3AE, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0x6E5D4F, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x9A9A9A, 1.0);
        case CKSkinLichessLight:   return CKHex(0x706D6A, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0xC9A8B0, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x9FB2CC, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x9BBBA8, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0x7E5964, 1.0);
        default:                   return CKHex(0xCBB7A1, 1.0);
    }
}

- (UIColor *)accentColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x4BA373, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0x3D6B4B, 1.0);
        case CKSkinLichessMatte:   return CKHex(0xD59120, 1.0);
        case CKSkinLichessLight:   return CKHex(0x1B78D0, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0xD9B36C, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0xD4A853, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0xC9B06B, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xA63650, 1.0);
        default:                   return CKHex(0xC89B54, 1.0);
    }
}

- (UIColor *)accentDarkColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x337852, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0x294B33, 1.0);
        case CKSkinLichessMatte:   return CKHex(0xA66E12, 1.0);
        case CKSkinLichessLight:   return CKHex(0x13599D, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0xA98443, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x9F7830, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x978042, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0x7D243A, 1.0);
        default:                   return CKHex(0x9E7332, 1.0);
    }
}

- (UIColor *)accentTextColor {
    if ([self isAccentTextLight]) return CKHex(0xFFFFFF, 1.0);
    switch (self.skin) {
        case CKSkinBordeauxVelvet: return CKHex(0x1E0C10, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x0D1724, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x0F1D15, 1.0);
        default:                   return CKHex(0x1F140A, 1.0);
    }
}

- (UIColor *)clockActiveBorderColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x4BA373, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0x3D6B4B, 1.0);
        case CKSkinLichessMatte:   return CKHex(0xD59120, 1.0);
        case CKSkinLichessLight:   return CKHex(0x629924, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0xD9B36C, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0xD4A853, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0xC9B06B, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xA63650, 1.0);
        default:                   return CKHex(0xE0A44A, 1.0);
    }
}

- (UIColor *)clockLowTimeColor {
    return CKHex(0xB93829, 1.0);
}

- (UIColor *)boardFrameColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x14171A, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xB59B76, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x1E1C19, 1.0);
        case CKSkinLichessLight:   return CKHex(0xC5C1BA, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x16070B, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x08101C, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x0A1510, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xC9A8B3, 1.0);
        default:                   return CKHex(0x1A100A, 1.0);
    }
}

- (UIColor *)separatorColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x363C45, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xD3C5AE, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x35322E, 1.0);
        case CKSkinLichessLight:   return CKHex(0xD8D4CE, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x522532, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x2A4060, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x2C4F3C, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xE0C8D0, 1.0);
        default:                   return CKHex(0x4D3628, 1.0);
    }
}

- (UIColor *)selectedCellBackgroundColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0x313842, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0xE8DEC9, 1.0);
        case CKSkinLichessMatte:   return CKHex(0x36322D, 1.0);
        case CKSkinLichessLight:   return CKHex(0xE4E1DC, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0x471F2A, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0x233856, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0x254434, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0xEEDCE2, 1.0);
        default:                   return CKHex(0x432D20, 1.0);
    }
}

- (UIColor *)sectionHeaderTextColor {
    switch (self.skin) {
        case CKSkinObsidianClub:   return CKHex(0xB8C2CE, 1.0);
        case CKSkinIvoryStudy:     return CKHex(0x524438, 1.0);
        case CKSkinLichessMatte:   return CKHex(0xCCCCCC, 1.0);
        case CKSkinLichessLight:   return CKHex(0x5C5955, 1.0);
        case CKSkinBordeauxVelvet: return CKHex(0xE0C2A0, 1.0);
        case CKSkinRoyalNavy:      return CKHex(0xBFD0E6, 1.0);
        case CKSkinEmeraldLibrary: return CKHex(0xBDD8C6, 1.0);
        case CKSkinSakuraPaper:    return CKHex(0x693746, 1.0);
        default:                   return CKHex(0xDFC9AE, 1.0);
    }
}

#pragma mark - Global iOS 6 Appearance

- (NSString *)skinKey {
    switch (self.skin) {
        case CKSkinObsidianClub:   return @"obsidian";
        case CKSkinIvoryStudy:     return @"ivory";
        case CKSkinLichessMatte:   return @"matte";
        case CKSkinLichessLight:   return @"lichess_light";
        case CKSkinBordeauxVelvet: return @"bordeaux";
        case CKSkinRoyalNavy:      return @"navy";
        case CKSkinEmeraldLibrary: return @"emerald";
        case CKSkinSakuraPaper:    return @"sakura";
        default:                   return @"walnut";
    }
}

- (void)applyGlobalAppearance {
    UIImage *navBg = [self navBarBackgroundImage];
    UINavigationBar *navApp = [UINavigationBar appearance];
    if (navBg) {
        [navApp setBackgroundImage:navBg forBarMetrics:UIBarMetricsDefault];
    }
    [navApp setTintColor:[self accentDarkColor]];
    BOOL light = [self isLightSkin];
    UIColor *titleCol = light ? CKHex(0x2B2016, 1.0) : CKHex(0xF6EDE0, 1.0);
    UIColor *shadowCol = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    NSValue *shadowOff = [NSValue valueWithUIOffset:UIOffsetMake(0, light ? 1.0 : -1.0)];
    [navApp setTitleTextAttributes:@{
        UITextAttributeFont: [UIFont fontWithName:@"Georgia-Bold" size:19.0],
        UITextAttributeTextColor: titleCol,
        UITextAttributeTextShadowColor: shadowCol,
        UITextAttributeTextShadowOffset: shadowOff
    }];

    UITabBar *tabApp = [UITabBar appearance];
    UIImage *tabBg = [self tabBarBackgroundImage];
    if (tabBg) {
        [tabApp setBackgroundImage:tabBg];
    }
    [tabApp setSelectedImageTintColor:[self accentColor]];
    UIColor *tabNormalCol = light ? CKHex(0x4A3C30, 1.0) : [self secondaryTextColor];
    UIColor *tabShadowCol = [UIColor clearColor];
    NSValue *tabShadowOff = [NSValue valueWithUIOffset:UIOffsetZero];
    [[UITabBarItem appearance] setTitleTextAttributes:@{
        UITextAttributeTextColor: tabNormalCol,
        UITextAttributeTextShadowColor: tabShadowCol,
        UITextAttributeTextShadowOffset: tabShadowOff,
        UITextAttributeFont: [UIFont fontWithName:@"HelveticaNeue-Bold" size:10.0]
    } forState:UIControlStateNormal];
    [[UITabBarItem appearance] setTitleTextAttributes:@{
        UITextAttributeTextColor: [self accentColor],
        UITextAttributeTextShadowColor: tabShadowCol,
        UITextAttributeTextShadowOffset: tabShadowOff,
        UITextAttributeFont: [UIFont fontWithName:@"HelveticaNeue-Bold" size:10.0]
    } forState:UIControlStateSelected];

    [[UISegmentedControl appearance] setTintColor:[self accentDarkColor]];
    [[UISwitch appearance] setOnTintColor:[self accentColor]];
    [[UISlider appearance] setMinimumTrackTintColor:[self accentColor]];
    [[UISlider appearance] setMaximumTrackTintColor:[self cardBorderColor]];
}

#pragma mark - Assets

- (UIImage *)bundlePNGAtSubpath:(NSString *)baseSubpath {
    NSString *resPath = [[NSBundle mainBundle] resourcePath];
    CGFloat scale = [[UIScreen mainScreen] scale];
    if (scale >= 2.0) {
        NSString *p2x = [resPath stringByAppendingPathComponent:[NSString stringWithFormat:@"%@@2x.png", baseSubpath]];
        UIImage *raw2x = [UIImage imageWithContentsOfFile:p2x];
        if (raw2x) {
            if (raw2x.scale < 2.0) {
                return [UIImage imageWithCGImage:raw2x.CGImage scale:2.0 orientation:UIImageOrientationUp];
            }
            return raw2x;
        }
    }
    NSString *p1x = [resPath stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.png", baseSubpath]];
    return [UIImage imageWithContentsOfFile:p1x];
}

- (UIImage *)bundleImageAtSubpath:(NSString *)subpath {
    NSString *resPath = [[NSBundle mainBundle] resourcePath];
    NSString *fullPath = [resPath stringByAppendingPathComponent:subpath];
    return [UIImage imageWithContentsOfFile:fullPath];
}

- (UIImage *)backgroundTileImage {
    NSString *subpath = nil;
    if (self.skin == CKSkinWalnutParlor) {
        subpath = @"Chrome/walnut_grain";
    } else if (self.skin == CKSkinObsidianClub) {
        subpath = @"Chrome/brushed_metal";
    }
    if (!subpath) return nil;
    UIImage *cached = [_chromeCache objectForKey:subpath];
    if (cached) return cached;
    UIImage *img = [self bundlePNGAtSubpath:subpath];
    if (img) [_chromeCache setObject:img forKey:subpath];
    return img;
}

- (UIImage *)cardTileImage {
    NSString *subpath = nil;
    if (self.skin == CKSkinWalnutParlor) {
        subpath = @"Chrome/leather_grain";
    } else if (self.skin == CKSkinIvoryStudy) {
        subpath = @"Chrome/linen_paper";
    }
    if (!subpath) return nil;
    UIImage *cached = [_chromeCache objectForKey:subpath];
    if (cached) return cached;
    UIImage *img = [self bundlePNGAtSubpath:subpath];
    if (img) [_chromeCache setObject:img forKey:subpath];
    return img;
}

- (UIColor *)backgroundPatternColor {
    NSString *key = [NSString stringWithFormat:@"bgpat_%ld", (long)self.skin];
    UIColor *cached = [_chromeCache objectForKey:key];
    if (cached) return cached;
    UIImage *tile = [self backgroundTileImage];
    UIColor *col = tile ? [UIColor colorWithPatternImage:tile] : [self backgroundColor];
    if (col) [_chromeCache setObject:col forKey:key];
    return col;
}

- (UIColor *)cardPatternColor {
    NSString *key = [NSString stringWithFormat:@"cardpat_%ld", (long)self.skin];
    UIColor *cached = [_chromeCache objectForKey:key];
    if (cached) return cached;
    UIImage *tile = [self cardTileImage];
    UIColor *col = tile ? [UIColor colorWithPatternImage:tile] : [self cardColor];
    if (col) [_chromeCache setObject:col forKey:key];
    return col;
}

- (UIImage *)navBarBackgroundImage {
    NSString *key = [NSString stringWithFormat:@"navbar_%@", [self skinKey]];
    UIImage *cached = [_chromeCache objectForKey:key];
    if (cached) return cached;
    UIImage *img = [self bundlePNGAtSubpath:[NSString stringWithFormat:@"Chrome/%@", key]];
    UIImage *resizable = [img resizableImageWithCapInsets:UIEdgeInsetsMake(0, 4, 0, 4)];
    if (resizable) [_chromeCache setObject:resizable forKey:key];
    return resizable;
}

- (UIImage *)tabBarBackgroundImage {
    NSString *key = [NSString stringWithFormat:@"tabbar_%@", [self skinKey]];
    UIImage *cached = [_chromeCache objectForKey:key];
    if (cached) return cached;
    UIImage *img = [self bundlePNGAtSubpath:[NSString stringWithFormat:@"Chrome/%@", key]];
    UIImage *resizable = [img resizableImageWithCapInsets:UIEdgeInsetsMake(0, 4, 0, 4)];
    if (resizable) [_chromeCache setObject:resizable forKey:key];
    return resizable;
}

- (UIImage *)boardImage {
    return [self boardImageForName:self.boardName ?: @"wood2"];
}

- (UIImage *)boardImageForName:(NSString *)name {
    if (!name.length) name = @"wood2";
    UIImage *cached = [_boardCache objectForKey:name];
    if (cached) return cached;

    NSString *suffix = ([[UIScreen mainScreen] scale] >= 2.0) ? @"@2x.jpg" : @".jpg";
    UIImage *img = [self bundleImageAtSubpath:[NSString stringWithFormat:@"Boards/%@%@", name, suffix]];
    if (!img) {
        img = [self bundleImageAtSubpath:[NSString stringWithFormat:@"Boards/%@.jpg", name]];
    }
    if (img) [_boardCache setObject:img forKey:name];
    return img;
}

- (UIImage *)pieceImageForCode:(NSString *)code {
    return [self pieceImageForCode:code set:self.pieceSet];
}

- (UIImage *)pieceImageForCode:(NSString *)code set:(NSString *)pieceSet {
    if (!pieceSet.length || code.length < 2 || [pieceSet isEqualToString:@"blindfold"]) return nil;
    NSString *key = [NSString stringWithFormat:@"%@_%@", pieceSet, code];
    UIImage *cached = [_pieceCache objectForKey:key];
    if (cached) return cached;

    UIImage *img = [self bundlePNGAtSubpath:[NSString stringWithFormat:@"Pieces/%@/%@", pieceSet, code]];
    if (img) [_pieceCache setObject:img forKey:key];
    return img;
}

- (UIImage *)flagImageForCountryCode:(NSString *)rawCode {
    if (![rawCode isKindOfClass:[NSString class]] || rawCode.length < 2) return nil;
    NSString *code = [[rawCode stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if (code.length == 0 || [code hasPrefix:@"_"]) return nil;

    NSString *cacheKey = [@"flag_" stringByAppendingString:code];
    UIImage *cached = [_chromeCache objectForKey:cacheKey];
    if (cached) return cached;

    NSString *resPath = [[NSBundle mainBundle] resourcePath];
    NSString *flagPath = [resPath stringByAppendingPathComponent:[NSString stringWithFormat:@"Flags/%@.png", code]];
    UIImage *rawFlag = [UIImage imageWithContentsOfFile:flagPath];
    if (!rawFlag && code.length > 2) {
        NSString *shortCode = [code substringToIndex:2];
        flagPath = [resPath stringByAppendingPathComponent:[NSString stringWithFormat:@"Flags/%@.png", shortCode]];
        rawFlag = [UIImage imageWithContentsOfFile:flagPath];
    }

    CGSize sz = CGSizeMake(22.0, 15.0);
    UIGraphicsBeginImageContextWithOptions(sz, NO, 0.0);
    CGRect r = CGRectMake(0.5, 0.5, sz.width - 1.0, sz.height - 1.0);
    UIBezierPath *clip = [UIBezierPath bezierPathWithRoundedRect:r cornerRadius:2.0];
    [clip addClip];

    if (rawFlag) {
        [rawFlag drawInRect:r];
    } else {
        NSString *badge = code.length > 2 ? [code substringToIndex:2] : code;
        [[UIColor colorWithWhite:0.14 alpha:0.92] setFill];
        UIRectFill(r);
        [[UIColor colorWithRed:0.95 green:0.90 blue:0.80 alpha:1.0] setFill];
        UIFont *f = [UIFont boldSystemFontOfSize:8.5];
        [badge drawInRect:CGRectMake(0, 2.0, sz.width, sz.height - 2) withFont:f lineBreakMode:NSLineBreakByClipping alignment:NSTextAlignmentCenter];
    }

    [[UIColor colorWithWhite:0.0 alpha:0.32] setStroke];
    clip.lineWidth = 0.75;
    [clip stroke];

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    if (img) [_chromeCache setObject:img forKey:cacheKey];
    return img;
}

- (UIImage *)uiIconNamed:(NSString *)name {
    if (name.length == 0) return nil;
    NSString *key = [NSString stringWithFormat:@"icon_%@", name];
    UIImage *cached = [_chromeCache objectForKey:key];
    if (cached) return cached;
    UIImage *img = [self bundlePNGAtSubpath:[NSString stringWithFormat:@"Icons/%@", name]];
    if (img) [_chromeCache setObject:img forKey:key];
    return img;
}

#pragma mark - Catalogs & Display Names

+ (NSArray *)allSkinNames {
    return @[
        CKL(@"Walnut Parlor"),
        CKL(@"Obsidian Club"),
        CKL(@"Ivory Study"),
        CKL(@"Lichess Matte"),
        CKL(@"Lichess Light"),
        CKL(@"Bordeaux Velvet"),
        CKL(@"Royal Navy"),
        CKL(@"Matcha Kyoto"),
        CKL(@"Sakura Washi")
    ];
}

+ (NSArray *)allBoardIds {
    return @[
        @"wood2", @"wood4", @"maple", @"marble", @"leather",
        @"green", @"blue",
        @"brown", @"wood", @"wood3", @"maple2",
        @"blue2", @"blue3", @"blue-marble",
        @"green-plastic", @"olive",
        @"purple", @"purple-diag",
        @"grey", @"metal", @"canvas2", @"ic", @"ncf-board", @"pink-pyramid"
    ];
}

+ (NSArray *)allBoardDisplayNames {
    return @[
        CKL(@"Walnut"), CKL(@"Mahogany"), CKL(@"Maple"), CKL(@"Carrara Marble"), CKL(@"Leather"),
        CKL(@"Tournament Green"), CKL(@"Blue Slate"),
        CKL(@"Classic Brown"), CKL(@"Light Wood"), CKL(@"Warm Wood"), CKL(@"Maple 2"),
        CKL(@"Ice Blue"), CKL(@"Cobalt Blue"), CKL(@"Blue Marble"),
        CKL(@"Green Plastic"), CKL(@"Olive"),
        CKL(@"Purple"), CKL(@"Purple Diag"),
        CKL(@"Grey"), CKL(@"Brushed Metal"), CKL(@"Canvas"), CKL(@"IC"), CKL(@"NCF Board"), CKL(@"Pink Pyramid")
    ];
}

+ (NSArray *)allPieceSets {
    return @[
        @"cburnett", @"merida", @"chessnut", @"alpha", @"maestro", @"staunty", @"pixel",
        @"fantasy", @"spatial", @"celtic", @"rhosgfx", @"pirouetti", @"letter",
        @"kiwen-suwi", @"firi", @"mpchess", @"totoy", @"papercut",
        @"blindfold"
    ];
}

+ (NSArray *)allPieceSetDisplayNames {
    return @[
        @"Cburnett", @"Merida", @"Chessnut", @"Alpha", @"Maestro", @"Staunty", @"Pixel",
        @"Fantasy", @"Spatial", @"Celtic", @"RhosGFX", @"Pirouetti", @"Letter",
        @"Kiwen-suwi", @"Firi", @"MPChess", @"Totoy", @"Papercut",
        CKL(@"Blindfold")
    ];
}

+ (NSArray *)allSoundPacks {
    return @[@"standard", @"sfx", @"piano", @"lisp", @"futuristic", @"nes", @"silent"];
}

+ (NSArray *)allSoundPackDisplayNames {
    return @[CKL(@"Standard"), @"SFX", CKL(@"Piano"), @"Lisp", CKL(@"Futuristic"), @"NES", CKL(@"Silent")];
}

+ (NSString *)displayNameForBoard:(NSString *)boardId {
    NSUInteger idx = [[self allBoardIds] indexOfObject:boardId ?: @""];
    return (idx != NSNotFound) ? [self allBoardDisplayNames][idx] : (boardId ?: @"Walnut");
}

+ (NSString *)displayNameForPieceSet:(NSString *)pieceId {
    NSUInteger idx = [[self allPieceSets] indexOfObject:pieceId ?: @""];
    return (idx != NSNotFound) ? [self allPieceSetDisplayNames][idx] : (pieceId ?: @"Cburnett");
}

+ (NSString *)displayNameForSoundPack:(NSString *)soundId {
    NSUInteger idx = [[self allSoundPacks] indexOfObject:soundId ?: @""];
    return (idx != NSNotFound) ? [self allSoundPackDisplayNames][idx] : (soundId ?: @"Standard");
}

+ (NSString *)displayNameForPuzzleTheme:(NSString *)themeId {
    NSDictionary *map = @{
        @"mix": CKL(@"Healthy Mix"),
        @"fork": CKL(@"Fork"),
        @"pin": CKL(@"Pin"),
        @"skewer": CKL(@"Skewer"),
        @"mateIn1": CKL(@"Mate in 1"),
        @"mateIn2": CKL(@"Mate in 2"),
        @"mateIn3": CKL(@"Mate in 3"),
        @"discoveredAttack": CKL(@"Discovered Attack"),
        @"sacrifice": CKL(@"Sacrifice"),
        @"endgame": CKL(@"Endgame"),
        @"opening": CKL(@"Opening"),
        @"crushing": CKL(@"Crushing"),
        @"defensiveMove": CKL(@"Defensive Move"),
        @"quietMove": CKL(@"Quiet Move"),
        @"backRankMate": CKL(@"Back-Rank Mate"),
        @"smotheredMate": CKL(@"Smothered Mate")
    };
    return map[themeId] ?: [themeId capitalizedString];
}

+ (NSString *)displayNameForTVChannel:(NSString *)channelId {
    NSDictionary *map = @{
        @"topRated": CKL(@"Top Rated"),
        @"best": CKL(@"Top Rated"),
        @"rapid": CKL(@"Rapid"),
        @"blitz": CKL(@"Blitz"),
        @"bullet": CKL(@"Bullet"),
        @"classical": CKL(@"Classical"),
        @"chess960": @"Chess960"
    };
    return map[channelId] ?: [channelId capitalizedString];
}

@end
