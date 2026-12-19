#import "CKPlayLobbyVC.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKRootContainerVC.h"
#import "CKGameVC.h"
#import "CKAuthManager.h"
#import "CKLichessAPI.h"

@interface CKPlayLobbyVC ()
@property (nonatomic, strong) CKNDJSONStream *activeSeekStream;
@property (nonatomic, strong) UIScrollView *scrollView;

// Top Guest Sign-In / Active Games Strip
@property (nonatomic, strong) CKLeatherPanel *topBannerPanel;
@property (nonatomic, strong) CKRecessedWellView *topBannerWell;
@property (nonatomic, strong) UILabel *topBannerLabel;
@property (nonatomic, strong) CKBrassButton *signInBannerBtn;
@property (nonatomic, strong) UIScrollView *activeGamesScroll;
@property (nonatomic, strong) NSArray *activeGames;

// Left / Top Card: Online Lichess Parlor
@property (nonatomic, strong) CKLeatherPanel *onlinePanel;
@property (nonatomic, strong) CKRecessedWellView *qpWell;
@property (nonatomic, strong) UISegmentedControl *ratedSegment;
@property (nonatomic, strong) UISegmentedControl *seekColorSegment;
@property (nonatomic, strong) NSMutableArray *quickPairButtons;
@property (nonatomic, strong) CKBrassButton *customSeekBtn;
@property (nonatomic, strong) CKBrassButton *cancelSeekBtn;
@property (nonatomic, strong) CKTaperedDividerView *onlineDivider;
@property (nonatomic, strong) CKBrassButton *challengeFriendBtn;
@property (nonatomic, strong) CKBrassButton *openLinkBtn;
@property (nonatomic, strong) UILabel *aiLevelTitleLabel;
@property (nonatomic, strong) CKRecessedWellView *aiPlaqueWell;
@property (nonatomic, strong) UILabel *aiValueLabel;
@property (nonatomic, strong) UISlider *aiLevelSlider;
@property (nonatomic, strong) CKBrassButton *challengeAIBtn;

// Right / Bottom Card: Offline & Tabletop Studio
@property (nonatomic, strong) CKLeatherPanel *offlinePanel;
@property (nonatomic, strong) CKRecessedWellView *sfWell;
@property (nonatomic, strong) UILabel *eloTitleLabel;
@property (nonatomic, strong) CKRecessedWellView *eloPlaqueWell;
@property (nonatomic, strong) UILabel *eloValueLabel;
@property (nonatomic, strong) UISlider *eloSlider;
@property (nonatomic, strong) UISegmentedControl *colorSegment;
@property (nonatomic, strong) CKBrassButton *playStockfishBtn;
@property (nonatomic, strong) CKTaperedDividerView *offlineDivider;
@property (nonatomic, strong) UILabel *tabletopTitleLabel;
@property (nonatomic, strong) UISegmentedControl *tabletopClockSegment;
@property (nonatomic, strong) UILabel *flipLbl;
@property (nonatomic, strong) UISwitch *tabletopFlipSwitch;
@property (nonatomic, strong) CKBrassButton *passAndPlayBtn;
@property (nonatomic, strong) CKBrassButton *resumeLocalBtn;
@end

@implementation CKPlayLobbyVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Play");
    }
    return self;
}

- (CKBrassButton *)makeTimeControlTile:(NSString *)timeStr category:(NSString *)cat iconName:(NSString *)iconName tag:(NSInteger)tag {
    CKBrassButton *btn = [CKBrassButton buttonWithTitle:@"" style:CKButtonStyleWalnut];
    btn.tag = tag;

    UIImage *icon = [[CKThemeManager sharedManager] uiIconNamed:iconName];
    if (icon) {
        UIImageView *iv = [[UIImageView alloc] initWithImage:icon];
        iv.tag = 5001;
        iv.frame = CGRectMake(6, 6, 13, 13);
        iv.alpha = 0.72;
        iv.userInteractionEnabled = NO;
        [btn addSubview:iv];
    }

    UILabel *topLbl = [[UILabel alloc] initWithFrame:CGRectZero];
    topLbl.tag = 5002;
    topLbl.backgroundColor = [UIColor clearColor];
    topLbl.textAlignment = NSTextAlignmentCenter;
    topLbl.font = [UIFont fontWithName:@"Menlo-Bold" size:16.0];
    topLbl.text = timeStr;
    topLbl.shadowOffset = CGSizeMake(0, -1);
    topLbl.userInteractionEnabled = NO;
    [btn addSubview:topLbl];

    UILabel *subLbl = [[UILabel alloc] initWithFrame:CGRectZero];
    subLbl.tag = 5003;
    subLbl.backgroundColor = [UIColor clearColor];
    subLbl.textAlignment = NSTextAlignmentCenter;
    subLbl.font = [UIFont fontWithName:@"HelveticaNeue" size:10.5];
    subLbl.text = cat;
    subLbl.userInteractionEnabled = NO;
    [btn addSubview:subLbl];

    [btn addTarget:self action:@selector(quickPairTapped:) forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

- (UISegmentedControl *)makeKingSegmentedControl {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIImage *kw = [tm uiIconNamed:@"king_white"] ?: (id)CKL(@"White");
    UIImage *kr = [tm uiIconNamed:@"king_random"] ?: (id)CKL(@"Random");
    UIImage *kb = [tm uiIconNamed:@"king_black"] ?: (id)CKL(@"Black");
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[kw, kr, kb]];
    seg.segmentedControlStyle = UISegmentedControlStyleBar;
    return seg;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Play");
    _quickPairButtons = [NSMutableArray array];

    _scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _scrollView.alwaysBounceVertical = YES;
    _scrollView.backgroundColor = [UIColor clearColor];
    [self.view addSubview:_scrollView];

    // 0. Top Guest Sign-In / Active Games Strip
    _topBannerPanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [_scrollView addSubview:_topBannerPanel];

    _topBannerWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_topBannerPanel addSubview:_topBannerWell];

    _topBannerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _topBannerLabel.backgroundColor = [UIColor clearColor];
    _topBannerLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:13.0];
    _topBannerLabel.numberOfLines = 2;
    [_topBannerPanel addSubview:_topBannerLabel];

    _signInBannerBtn = [CKBrassButton buttonWithTitle:CKL(@"Sign In to Lichess") style:CKButtonStyleBrass];
    _signInBannerBtn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0];
    [_signInBannerBtn addTarget:self action:@selector(signInTapped) forControlEvents:UIControlEventTouchUpInside];
    [_topBannerPanel addSubview:_signInBannerBtn];

    _activeGamesScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _activeGamesScroll.backgroundColor = [UIColor clearColor];
    _activeGamesScroll.showsHorizontalScrollIndicator = NO;
    _activeGamesScroll.hidden = YES;
    [_topBannerPanel addSubview:_activeGamesScroll];

    // 1. Online Lichess Parlor
    _onlinePanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [_scrollView addSubview:_onlinePanel];

    UILabel *qpTitle = [self sectionTitle:CKL(@"Online Play")];
    qpTitle.tag = 201;
    [_onlinePanel addSubview:qpTitle];

    _qpWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_onlinePanel addSubview:_qpWell];

    _ratedSegment = [[UISegmentedControl alloc] initWithItems:@[CKL(@"Rated"), CKL(@"Casual")]];
    _ratedSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    _ratedSegment.selectedSegmentIndex = 0;
    [_onlinePanel addSubview:_ratedSegment];

    _seekColorSegment = [self makeKingSegmentedControl];
    _seekColorSegment.selectedSegmentIndex = 1; // Random
    [_onlinePanel addSubview:_seekColorSegment];

    NSArray *tileSpecs = @[
        @[@"10+0", CKL(@"Rapid"), @"tc_rapid"],
        @[@"10+5", CKL(@"Rapid"), @"tc_rapid"],
        @[@"15+10", CKL(@"Rapid"), @"tc_rapid"],
        @[@"30+0", CKL(@"Classical"), @"tc_classical"],
        @[@"30+20", CKL(@"Classical"), @"tc_classical"],
        @[@"3d", CKL(@"Corresp."), @"tc_corr"]
    ];
    for (NSInteger i = 0; i < (NSInteger)tileSpecs.count; ++i) {
        NSArray *spec = tileSpecs[i];
        CKBrassButton *btn = [self makeTimeControlTile:spec[0] category:spec[1] iconName:spec[2] tag:i];
        [_onlinePanel addSubview:btn];
        [_quickPairButtons addObject:btn];
    }

    _customSeekBtn = [CKBrassButton buttonWithTitle:CKL(@"Custom Seek...") style:CKButtonStyleBrass];
    [_customSeekBtn addTarget:self action:@selector(customSeekTapped) forControlEvents:UIControlEventTouchUpInside];
    [_onlinePanel addSubview:_customSeekBtn];

    _cancelSeekBtn = [CKBrassButton buttonWithTitle:CKL(@"Cancel Seek") style:CKButtonStyleCrimson];
    _cancelSeekBtn.hidden = YES;
    [_cancelSeekBtn addTarget:self action:@selector(cancelSeekTapped) forControlEvents:UIControlEventTouchUpInside];
    [_onlinePanel addSubview:_cancelSeekBtn];

    _onlineDivider = [[CKTaperedDividerView alloc] initWithFrame:CGRectZero];
    [_onlinePanel addSubview:_onlineDivider];

    _challengeFriendBtn = [CKBrassButton buttonWithTitle:CKL(@"Challenge a Friend") style:CKButtonStyleWalnut];
    [_challengeFriendBtn addTarget:self action:@selector(challengeFriendTapped) forControlEvents:UIControlEventTouchUpInside];
    [_onlinePanel addSubview:_challengeFriendBtn];

    _openLinkBtn = [CKBrassButton buttonWithTitle:CKL(@"Create Open Link") style:CKButtonStyleWalnut];
    [_openLinkBtn addTarget:self action:@selector(openChallengeTapped) forControlEvents:UIControlEventTouchUpInside];
    [_onlinePanel addSubview:_openLinkBtn];

    _aiLevelTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _aiLevelTitleLabel.backgroundColor = [UIColor clearColor];
    _aiLevelTitleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0];
    _aiLevelTitleLabel.text = CKL(@"Lichess Server AI Level");
    [_onlinePanel addSubview:_aiLevelTitleLabel];

    _aiPlaqueWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_onlinePanel addSubview:_aiPlaqueWell];

    _aiValueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _aiValueLabel.backgroundColor = [UIColor clearColor];
    _aiValueLabel.textAlignment = NSTextAlignmentCenter;
    _aiValueLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:13.0];
    _aiValueLabel.text = @"3";
    [_aiPlaqueWell addSubview:_aiValueLabel];

    _aiLevelSlider = [[UISlider alloc] initWithFrame:CGRectZero];
    _aiLevelSlider.minimumValue = 1;
    _aiLevelSlider.maximumValue = 8;
    _aiLevelSlider.value = 3;
    [_aiLevelSlider addTarget:self action:@selector(aiLevelChanged:) forControlEvents:UIControlEventValueChanged];
    [_onlinePanel addSubview:_aiLevelSlider];

    _challengeAIBtn = [CKBrassButton buttonWithTitle:CKL(@"Play vs. Lichess AI") style:CKButtonStyleBrass];
    [_challengeAIBtn addTarget:self action:@selector(playLichessAITapped) forControlEvents:UIControlEventTouchUpInside];
    [_onlinePanel addSubview:_challengeAIBtn];

    // 2. Offline & Tabletop Studio
    _offlinePanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [_scrollView addSubview:_offlinePanel];

    UILabel *offTitle = [self sectionTitle:CKL(@"Offline Play")];
    offTitle.tag = 101;
    [_offlinePanel addSubview:offTitle];

    _sfWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_offlinePanel addSubview:_sfWell];

    _eloTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _eloTitleLabel.backgroundColor = [UIColor clearColor];
    _eloTitleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0];
    _eloTitleLabel.text = CKL(@"Stockfish 11 Elo");
    [_offlinePanel addSubview:_eloTitleLabel];

    _eloPlaqueWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_offlinePanel addSubview:_eloPlaqueWell];

    _eloValueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _eloValueLabel.backgroundColor = [UIColor clearColor];
    _eloValueLabel.textAlignment = NSTextAlignmentCenter;
    _eloValueLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:13.0];
    _eloValueLabel.text = @"1500";
    [_eloPlaqueWell addSubview:_eloValueLabel];

    _eloSlider = [[UISlider alloc] initWithFrame:CGRectZero];
    _eloSlider.minimumValue = 800;
    _eloSlider.maximumValue = 3000;
    _eloSlider.value = 1500;
    [_eloSlider addTarget:self action:@selector(eloChanged:) forControlEvents:UIControlEventValueChanged];
    [_offlinePanel addSubview:_eloSlider];

    _colorSegment = [self makeKingSegmentedControl];
    _colorSegment.selectedSegmentIndex = 0; // White
    [_offlinePanel addSubview:_colorSegment];

    _playStockfishBtn = [CKBrassButton buttonWithTitle:CKL(@"Play vs. Stockfish 11") style:CKButtonStyleBrass];
    [_playStockfishBtn addTarget:self action:@selector(startStockfishGame) forControlEvents:UIControlEventTouchUpInside];
    [_offlinePanel addSubview:_playStockfishBtn];

    _offlineDivider = [[CKTaperedDividerView alloc] initWithFrame:CGRectZero];
    [_offlinePanel addSubview:_offlineDivider];

    _tabletopTitleLabel = [self sectionTitle:CKL(@"Tabletop Pass & Play")];
    _tabletopTitleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:15.0];
    [_offlinePanel addSubview:_tabletopTitleLabel];

    _tabletopClockSegment = [[UISegmentedControl alloc] initWithItems:@[@"5+0", @"10+0", @"15+10", CKL(@"Off")]];
    _tabletopClockSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    _tabletopClockSegment.selectedSegmentIndex = 1;
    [_offlinePanel addSubview:_tabletopClockSegment];

    _flipLbl = [[UILabel alloc] initWithFrame:CGRectZero];
    _flipLbl.backgroundColor = [UIColor clearColor];
    _flipLbl.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.5];
    _flipLbl.text = CKL(@"Tabletop 180° Black Pieces");
    [_offlinePanel addSubview:_flipLbl];

    _tabletopFlipSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    _tabletopFlipSwitch.on = NO;
    [_offlinePanel addSubview:_tabletopFlipSwitch];

    _passAndPlayBtn = [CKBrassButton buttonWithTitle:CKL(@"Start Tabletop Game") style:CKButtonStyleWalnut];
    [_passAndPlayBtn addTarget:self action:@selector(startPassAndPlay) forControlEvents:UIControlEventTouchUpInside];
    [_offlinePanel addSubview:_passAndPlayBtn];

    _resumeLocalBtn = [CKBrassButton buttonWithTitle:CKL(@"Resume Paused Game") style:CKButtonStyleBrass];
    _resumeLocalBtn.hidden = ![CKGameVC hasSavedLocalGame];
    [_resumeLocalBtn addTarget:self action:@selector(resumeLocalTapped) forControlEvents:UIControlEventTouchUpInside];
    [_offlinePanel addSubview:_resumeLocalBtn];

    [self applyTheme];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(refreshBannerAndGames)
                                                 name:CKAuthStateDidChangeNotification
                                               object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    _resumeLocalBtn.hidden = ![CKGameVC hasSavedLocalGame];
    [self refreshBannerAndGames];
}

- (void)dealloc {
    [_activeSeekStream stop];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UILabel *)sectionTitle:(NSString *)text {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectZero];
    l.backgroundColor = [UIColor clearColor];
    l.font = [UIFont fontWithName:@"Georgia-Bold" size:16.0];
    l.shadowOffset = CGSizeMake(0, -1);
    l.text = text;
    return l;
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [UIColor clearColor];

    BOOL light = [tm isLightSkin];
    UIColor *hdrShadow = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    CGSize hdrOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    for (UILabel *lbl in @[(UILabel *)[_offlinePanel viewWithTag:101],
                           (UILabel *)[_onlinePanel viewWithTag:201],
                           _tabletopTitleLabel, _aiLevelTitleLabel, _eloTitleLabel]) {
        lbl.textColor = [tm primaryTextColor];
        lbl.shadowColor = hdrShadow;
        lbl.shadowOffset = hdrOffset;
    }

    for (CKBrassButton *btn in _quickPairButtons) {
        UILabel *top = (UILabel *)[btn viewWithTag:5002];
        UILabel *sub = (UILabel *)[btn viewWithTag:5003];
        top.textColor = [tm primaryTextColor];
        top.shadowColor = hdrShadow;
        top.shadowOffset = hdrOffset;
        sub.textColor = [tm secondaryTextColor];
    }

    _topBannerLabel.textColor = [tm primaryTextColor];
    _flipLbl.textColor = [tm secondaryTextColor];
    _eloValueLabel.textColor = [tm accentColor];
    _aiValueLabel.textColor = [tm accentColor];
    _ratedSegment.tintColor = [tm accentDarkColor];
    _seekColorSegment.tintColor = [tm accentDarkColor];
    _colorSegment.tintColor = [tm accentDarkColor];
    _tabletopClockSegment.tintColor = [tm accentDarkColor];
}

- (void)refreshBannerAndGames {
    BOOL signedIn = [[CKAuthManager sharedManager] isSignedIn];
    if (!signedIn) {
        _topBannerPanel.hidden = NO;
        _signInBannerBtn.hidden = NO;
        _activeGamesScroll.hidden = YES;
        _topBannerLabel.hidden = NO;
        _topBannerLabel.text = CKL(@"Guest Mode — Sign in to Lichess to play online, challenge friends, and sync ratings.");
        [self.view setNeedsLayout];
        return;
    }

    _signInBannerBtn.hidden = YES;
    _topBannerLabel.hidden = YES;
    if (_activeGames.count == 0) {
        _topBannerPanel.hidden = YES;
        [self.view setNeedsLayout];
    }
    [[CKLichessAPI sharedAPI] getPlayingGamesWithCompletion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        NSDictionary *json = [jsonObject isKindOfClass:[NSDictionary class]] ? jsonObject : nil;
        NSArray *nowPlaying = json[@"nowPlaying"];
        self.activeGames = [nowPlaying isKindOfClass:[NSArray class]] ? nowPlaying : @[];
        [self rebuildActiveGamesStrip];
    }];
}

- (void)rebuildActiveGamesStrip {
    for (UIView *v in _activeGamesScroll.subviews) [v removeFromSuperview];
    if (_activeGames.count == 0) {
        _activeGamesScroll.hidden = YES;
        _topBannerLabel.hidden = YES;
        _topBannerPanel.hidden = [[CKAuthManager sharedManager] isSignedIn];
        [self.view setNeedsLayout];
        return;
    }

    _topBannerPanel.hidden = NO;
    _activeGamesScroll.hidden = NO;
    _topBannerLabel.hidden = YES;
    CGFloat x = 0;
    for (NSInteger i = 0; i < (NSInteger)_activeGames.count; ++i) {
        NSDictionary *g = _activeGames[i];
        NSString *opp = g[@"opponent"][@"username"] ?: CKL(@"Opponent");
        BOOL myTurn = [g[@"isMyTurn"] boolValue];
        NSString *title = [NSString stringWithFormat:@"%@%@", myTurn ? @"● " : @"", opp];
        CKBrassButton *card = [CKBrassButton buttonWithTitle:title style:myTurn ? CKButtonStyleBrass : CKButtonStyleWalnut];
        card.frame = CGRectMake(x, 4, 152, 42);
        card.tag = i;
        card.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.0];
        [card addTarget:self action:@selector(activeGameTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_activeGamesScroll addSubview:card];
        x += 160;
    }
    _activeGamesScroll.contentSize = CGSizeMake(MAX(x, _activeGamesScroll.bounds.size.width), 50);
    [self.view setNeedsLayout];
}

- (void)activeGameTapped:(UIButton *)sender {
    if (sender.tag < 0 || sender.tag >= (NSInteger)_activeGames.count) return;
    NSDictionary *g = _activeGames[sender.tag];
    NSString *gameId = g[@"gameId"] ?: g[@"fullId"];
    if (gameId.length > 0) {
        CKGameVC *vc = [[CKGameVC alloc] init];
        vc.gameMode = CKGameModeOnlineLive;
        vc.onlineGameId = gameId;
        [[CKRootContainerVC sharedRoot] presentGameViewController:vc];
    }
}

#pragma mark - Actions

- (void)signInTapped {
    [[CKRootContainerVC sharedRoot] selectTab:CKAppTabClub];
}

- (void)eloChanged:(UISlider *)sender {
    NSInteger val = ((NSInteger)round(sender.value / 50.0)) * 50;
    _eloValueLabel.text = [NSString stringWithFormat:@"%ld", (long)val];
}

- (void)aiLevelChanged:(UISlider *)sender {
    NSInteger lvl = (NSInteger)round(sender.value);
    _aiValueLabel.text = [NSString stringWithFormat:@"%ld", (long)lvl];
}

- (void)startStockfishGame {
    NSInteger elo = ((NSInteger)round(_eloSlider.value / 50.0)) * 50;
    NSInteger c = 0;
    if (_colorSegment.selectedSegmentIndex == 1) c = arc4random_uniform(2);
    else if (_colorSegment.selectedSegmentIndex == 2) c = 1;
    CKGameVC *game = [CKGameVC stockfishGameWithColor:c elo:elo time:600.0 increment:5.0];
    [[CKRootContainerVC sharedRoot] presentGameViewController:game];
}

- (void)startPassAndPlay {
    double secs[] = {300.0, 600.0, 900.0, 0.0};
    double incs[] = {0.0, 0.0, 10.0, 0.0};
    NSInteger idx = MAX(0, MIN(3, _tabletopClockSegment.selectedSegmentIndex));
    CKGameVC *game = [CKGameVC passAndPlayGameWithTime:secs[idx] increment:incs[idx] tabletopFlip:_tabletopFlipSwitch.on];
    [[CKRootContainerVC sharedRoot] presentGameViewController:game];
}

- (void)resumeLocalTapped {
    CKGameVC *game = [CKGameVC resumeSavedLocalGame];
    if (game) {
        [[CKRootContainerVC sharedRoot] presentGameViewController:game];
    }
}

- (NSString *)selectedSeekColorString {
    if (_seekColorSegment.selectedSegmentIndex == 0) return @"white";
    if (_seekColorSegment.selectedSegmentIndex == 2) return @"black";
    return @"random";
}

- (void)quickPairTapped:(UIButton *)sender {
    if (![[CKAuthManager sharedManager] isSignedIn]) {
        [CKAlert showAlertWithTitle:CKL(@"Sign In Required")
                            message:CKL(@"Sign in on the Club tab (OAuth or Personal Access Token) to play online rated games.")
                        cancelTitle:CKL(@"OK")
                       confirmTitle:CKL(@"Go to Club")
                         completion:^(BOOL confirmed) {
            if (confirmed) [[CKRootContainerVC sharedRoot] selectTab:CKAppTabClub];
        }];
        return;
    }

    NSInteger mins[] = {10, 10, 15, 30, 30, 0};
    NSInteger incs[] = {0, 5, 10, 0, 20, 0};
    NSInteger days[] = {0, 0, 0, 0, 0, 3};
    NSInteger idx = sender.tag;
    if (idx < 0 || idx > 5) return;

    [self startSeekMinutes:mins[idx] increment:incs[idx] days:days[idx] variant:@"standard" ratingRange:nil];
}

- (void)customSeekTapped {
    if (![[CKAuthManager sharedManager] isSignedIn]) {
        [CKAlert showAlertWithTitle:CKL(@"Sign In Required") message:CKL(@"Please sign in on the Club tab first.") cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        return;
    }
    NSArray *presets = @[@"10+0 Standard", @"15+10 Standard", @"30+0 Standard", @"10+0 Chess960", @"3d Correspondence"];
    [CKAlert showActionSheetWithTitle:CKL(@"Custom Seek (Board API)")
                               inView:self.view
                          cancelTitle:CKL(@"Cancel")
                     destructiveTitle:nil
                          otherTitles:presets
                           completion:^(NSInteger idx, BOOL isCancel, BOOL isDest) {
        if (isCancel || idx < 0) return;
        if (idx == 0) [self startSeekMinutes:10 increment:0 days:0 variant:@"standard" ratingRange:nil];
        else if (idx == 1) [self startSeekMinutes:15 increment:10 days:0 variant:@"standard" ratingRange:nil];
        else if (idx == 2) [self startSeekMinutes:30 increment:0 days:0 variant:@"standard" ratingRange:nil];
        else if (idx == 3) [self startSeekMinutes:10 increment:0 days:0 variant:@"chess960" ratingRange:nil];
        else [self startSeekMinutes:0 increment:0 days:3 variant:@"standard" ratingRange:nil];
    }];
}

- (void)startSeekMinutes:(NSInteger)mins increment:(NSInteger)inc days:(NSInteger)days variant:(NSString *)variant ratingRange:(NSString *)range {
    [_activeSeekStream stop];
    _cancelSeekBtn.hidden = NO;
    _customSeekBtn.hidden = YES;

    BOOL rated = (_ratedSegment.selectedSegmentIndex == 0);
    __weak typeof(self) weakSelf = self;
    _activeSeekStream = [[CKLichessAPI sharedAPI] seekGameRated:rated
                                                           time:mins
                                                      increment:inc
                                                           days:days
                                                        variant:variant
                                                          color:[self selectedSeekColorString]
                                                    ratingRange:range
                                                     completion:^(NSDictionary *json) {
        [weakSelf cancelSeekTapped];
    } errorHandler:^(NSError *error, NSInteger statusCode) {
        [weakSelf cancelSeekTapped];
        if (statusCode == 400) {
            [CKAlert showAlertWithTitle:CKL(@"Seek Rejected")
                                message:CKL(@"Lichess Board API requires Rapid (≥8m), Classical, or Correspondence for public seeks. Use Challenge a Friend for Blitz.")
                            cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        }
    }];
}

- (void)cancelSeekTapped {
    [_activeSeekStream stop];
    _activeSeekStream = nil;
    _cancelSeekBtn.hidden = YES;
    _customSeekBtn.hidden = NO;
}

- (void)challengeFriendTapped {
    if (![[CKAuthManager sharedManager] isSignedIn]) {
        [CKAlert showAlertWithTitle:CKL(@"Sign In Required") message:CKL(@"Sign in on the Club tab to challenge friends.") cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        return;
    }
    [CKAlert showTextInputWithTitle:CKL(@"Challenge a Friend")
                            message:CKL(@"Enter Lichess username:")
                        placeholder:CKL(@"Username")
                        cancelTitle:CKL(@"Cancel")
                       confirmTitle:CKL(@"Next")
                         completion:^(BOOL confirmed, NSString *text) {
        if (!confirmed || text.length == 0) return;
        NSArray *tcTitles = @[@"3+0 Blitz", @"3+2 Blitz", @"5+0 Blitz", @"5+3 Blitz", @"10+0 Rapid", @"15+10 Rapid", @"3d Corresp."];
        [CKAlert showActionSheetWithTitle:[NSString stringWithFormat:@"%@ %@", CKL(@"Challenge"), text]
                                   inView:self.view
                              cancelTitle:CKL(@"Cancel")
                         destructiveTitle:nil
                              otherTitles:tcTitles
                               completion:^(NSInteger idx, BOOL isCancel, BOOL isDest) {
            if (isCancel || idx < 0) return;
            NSInteger limits[] = {180, 180, 300, 300, 600, 900, 0};
            NSInteger incs[]   = {0, 2, 0, 3, 0, 10, 0};
            NSInteger days[]   = {0, 0, 0, 0, 0, 0, 3};
            BOOL rated = (self.ratedSegment.selectedSegmentIndex == 0);
            [[CKLichessAPI sharedAPI] challengeUser:text
                                              rated:rated
                                            timeSec:limits[idx]
                                          increment:incs[idx]
                                               days:days[idx]
                                              color:[self selectedSeekColorString]
                                            variant:@"standard"
                                         completion:^(NSInteger statusCode, id jsonObject, NSError *err) {
                NSString *msg = err ? err.localizedDescription : [NSString stringWithFormat:@"Challenge sent to %@ (%@)!", text, tcTitles[idx]];
                [CKAlert showAlertWithTitle:err ? CKL(@"Challenge Error") : CKL(@"Challenge Sent") message:msg cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
            }];
        }];
    }];
}

- (void)openChallengeTapped {
    if (![[CKAuthManager sharedManager] isSignedIn]) {
        [CKAlert showAlertWithTitle:CKL(@"Sign In Required") message:CKL(@"Sign in on the Club tab to create an open challenge.") cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        return;
    }
    [[CKLichessAPI sharedAPI] createOpenChallengeRated:NO timeSec:600 increment:0 variant:@"standard" completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        NSDictionary *json = [jsonObject isKindOfClass:[NSDictionary class]] ? jsonObject : nil;
        NSString *url = json[@"challenge"][@"url"] ?: json[@"url"];
        if (url.length > 0) {
            [[UIPasteboard generalPasteboard] setString:url];
            [CKAlert showAlertWithTitle:CKL(@"Open Challenge Ready")
                                message:[NSString stringWithFormat:@"%@\n%@", CKL(@"Copied to clipboard:"), url]
                            cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        } else {
            [CKAlert showAlertWithTitle:CKL(@"Challenge Error") message:error.localizedDescription ?: CKL(@"Could not create open challenge.") cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        }
    }];
}

- (void)playLichessAITapped {
    if (![[CKAuthManager sharedManager] isSignedIn]) {
        [CKAlert showAlertWithTitle:CKL(@"Sign In Required") message:CKL(@"Sign in on the Club tab to play Lichess Server AI, or use Offline Stockfish 11.") cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        return;
    }
    NSInteger lvl = (NSInteger)round(_aiLevelSlider.value);
    [[CKLichessAPI sharedAPI] challengeAILevel:lvl
                                       timeSec:600
                                     increment:5
                                          days:0
                                         color:[self selectedSeekColorString]
                                       variant:@"standard"
                                    completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        if (error) {
            [CKAlert showAlertWithTitle:CKL(@"AI Challenge Failed") message:error.localizedDescription cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        }
    }];
}

#pragma mark - Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    _scrollView.frame = self.view.bounds;

    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
    BOOL isLandscape = (sz.width > sz.height);
    CGFloat pad = isPad ? 16.0 : 12.0;
    CGFloat y = pad;

    // Top Banner (Guest Sign-in or Active Games — hidden when signed in with no ongoing games)
    CGFloat bannerW = sz.width - pad * 2;
    if (!_topBannerPanel.hidden) {
        CGFloat bannerH = _activeGamesScroll.hidden ? 64.0 : 68.0;
        _topBannerPanel.frame = CGRectMake(pad, y, bannerW, bannerH);
        _topBannerWell.frame = CGRectMake(10, 8, bannerW - 20, bannerH - 16);
        if (!_activeGamesScroll.hidden) {
            _activeGamesScroll.frame = CGRectMake(14, 9, bannerW - 28, 50);
        } else if (!_signInBannerBtn.hidden) {
            CGFloat btnW = MIN(190.0, floor(bannerW * 0.35));
            _topBannerLabel.frame = CGRectMake(18, 10, bannerW - btnW - 42, bannerH - 20);
            _signInBannerBtn.frame = CGRectMake(bannerW - btnW - 14, (bannerH - 36) * 0.5, btnW, 36);
        } else {
            _topBannerLabel.frame = CGRectMake(18, 10, bannerW - 36, bannerH - 20);
        }
        y += bannerH + pad;
    }

    BOOL hasResume = !_resumeLocalBtn.hidden;
    CGFloat baseOfflineH = hasResume ? 446.0 : 396.0;
    CGFloat onlineH = 446.0;
    CGFloat offlineH = (isPad && isLandscape) ? MAX(onlineH, baseOfflineH) : baseOfflineH;

    if (isPad && isLandscape) {
        // Side-by-side Equal-Height Parlor Studio on iPad Landscape
        CGFloat colW = floor((sz.width - pad * 3) * 0.5);
        _onlinePanel.frame = CGRectMake(pad, y, colW, onlineH);
        [self layoutOnlineInsideWidth:colW height:onlineH];

        _offlinePanel.frame = CGRectMake(pad * 2 + colW, y, colW, offlineH);
        [self layoutOfflineInsideWidth:colW height:offlineH];

        _scrollView.contentSize = CGSizeMake(sz.width, y + onlineH + pad);
    } else {
        // Full-width Vertical Stack on iPad Portrait & iPhone (no empty bottom void!)
        _onlinePanel.frame = CGRectMake(pad, y, bannerW, onlineH);
        [self layoutOnlineInsideWidth:bannerW height:onlineH];
        y += onlineH + pad;

        _offlinePanel.frame = CGRectMake(pad, y, bannerW, offlineH);
        [self layoutOfflineInsideWidth:bannerW height:offlineH];
        y += offlineH + pad;

        _scrollView.contentSize = CGSizeMake(sz.width, y);
    }
}

- (void)layoutOnlineInsideWidth:(CGFloat)w height:(CGFloat)h {
    [_onlinePanel viewWithTag:201].frame = CGRectMake(14, 12, w - 28, 22);
    _qpWell.frame = CGRectMake(12, 38, w - 24, 206);

    CGFloat half = floor((w - 48) * 0.5);
    _ratedSegment.frame = CGRectMake(18, 46, half, 30);
    _seekColorSegment.frame = CGRectMake(18 + half + 8, 46, w - 36 - half - 8, 30);

    NSInteger cols = 3;
    CGFloat gap = 8.0;
    CGFloat btnW = floor((w - 36 - gap * (cols - 1)) / cols);
    CGFloat btnH = 50.0;
    for (NSInteger i = 0; i < (NSInteger)_quickPairButtons.count; ++i) {
        NSInteger r = i / cols;
        NSInteger c = i % cols;
        CKBrassButton *b = _quickPairButtons[i];
        b.frame = CGRectMake(18 + c * (btnW + gap), 84 + r * (btnH + gap), btnW, btnH);
        [b viewWithTag:5002].frame = CGRectMake(4, 7, btnW - 8, 22);
        [b viewWithTag:5003].frame = CGRectMake(4, 29, btnW - 8, 15);
    }
    _customSeekBtn.frame = CGRectMake(18, 198, w - 36, 38);
    _cancelSeekBtn.frame = _customSeekBtn.frame;

    _onlineDivider.frame = CGRectMake(16, 254, w - 32, 2);

    CGFloat halfBtn = floor((w - 36) * 0.5);
    _challengeFriendBtn.frame = CGRectMake(14, 266, halfBtn, 40);
    _openLinkBtn.frame = CGRectMake(14 + halfBtn + 8, 266, w - 28 - halfBtn - 8, 40);

    _aiLevelTitleLabel.frame = CGRectMake(14, 320, w - 88, 24);
    _aiPlaqueWell.frame = CGRectMake(w - 68, 318, 54, 26);
    _aiValueLabel.frame = _aiPlaqueWell.bounds;
    _aiLevelSlider.frame = CGRectMake(14, 348, w - 28, 28);
    _challengeAIBtn.frame = CGRectMake(14, h - 54, w - 28, 40);
}

- (void)layoutOfflineInsideWidth:(CGFloat)w height:(CGFloat)h {
    [_offlinePanel viewWithTag:101].frame = CGRectMake(14, 12, w - 28, 22);
    _sfWell.frame = CGRectMake(12, 38, w - 24, 174);

    _eloTitleLabel.frame = CGRectMake(20, 48, w - 106, 24);
    _eloPlaqueWell.frame = CGRectMake(w - 80, 46, 60, 26);
    _eloValueLabel.frame = _eloPlaqueWell.bounds;
    _eloSlider.frame = CGRectMake(20, 76, w - 40, 28);
    _colorSegment.frame = CGRectMake(20, 112, w - 40, 30);
    _playStockfishBtn.frame = CGRectMake(20, 154, w - 40, 44);

    _offlineDivider.frame = CGRectMake(16, 224, w - 32, 2);

    _tabletopTitleLabel.frame = CGRectMake(14, 238, w - 28, 22);
    _tabletopClockSegment.frame = CGRectMake(14, 268, w - 28, 30);
    _flipLbl.frame = CGRectMake(14, 308, w - 110, 28);
    _tabletopFlipSwitch.frame = CGRectMake(w - 94, 308, 79, 27);
    CGFloat btnBottom = _resumeLocalBtn.hidden ? (h - 54) : (h - 104);
    _passAndPlayBtn.frame = CGRectMake(14, btnBottom, w - 28, 42);
    _resumeLocalBtn.frame = CGRectMake(14, h - 54, w - 28, 42);
}

@end
