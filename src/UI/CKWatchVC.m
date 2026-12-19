#import "CKWatchVC.h"
#import "CKBoardView.h"
#import "CKClockView.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKLichessAPI.h"
#import "CKChessBridge.h"
#import "CKRootContainerVC.h"
#import "CKPlayerProfilePopup.h"

@interface CKWatchVC () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) CKBoardView *boardView;

@property (nonatomic, strong) CKLeatherPanel *inspectorPanel;
@property (nonatomic, strong) UIImageView *topColorBadge;
@property (nonatomic, strong) UIImageView *topFlagView;
@property (nonatomic, strong) UILabel *topPlayerLabel;
@property (nonatomic, strong) CKClockView *topClock;

@property (nonatomic, strong) UIImageView *bottomColorBadge;
@property (nonatomic, strong) UIImageView *bottomFlagView;
@property (nonatomic, strong) UILabel *bottomPlayerLabel;
@property (nonatomic, strong) CKClockView *bottomClock;

@property (nonatomic, strong) CKRecessedWellView *notationWell;
@property (nonatomic, strong) UITableView *notationTable;
@property (nonatomic, strong) UIActivityIndicatorView *loadingSpinner;
@property (nonatomic, strong) UILabel *loadingLabel;

@property (nonatomic, strong) CKBrassButton *prevBtn;
@property (nonatomic, strong) CKBrassButton *nextBtn;
@property (nonatomic, strong) UIScrollView *phoneMoveRibbon;
@property (nonatomic, strong) CKBrassButton *channelBtn;
@property (nonatomic, strong) CKBrassButton *flipBtn;

@property (nonatomic, copy) NSString *selectedChannel;
@property (nonatomic, strong) CKNDJSONStream *tvStream;
@property (nonatomic, strong) CKChessPosition *tvPos;
@property (nonatomic, strong) NSMutableArray *sanHistory;
@property (nonatomic, strong) NSMutableArray *fenHistory;
@property (nonatomic, assign) NSInteger viewPly; // -1 = live
@property (nonatomic, strong) NSTimer *clockTimer;
@property (nonatomic, assign) double whiteClockSec;
@property (nonatomic, assign) double blackClockSec;
@property (nonatomic, assign) NSTimeInterval lastClockTick;
@property (nonatomic, assign) BOOL hasTVClocks;
@property (nonatomic, assign) BOOL hasTVFeed;
@property (nonatomic, copy) NSString *whiteFlagCode;
@property (nonatomic, copy) NSString *blackFlagCode;
@property (nonatomic, copy) NSString *whiteTitle;
@property (nonatomic, copy) NSString *blackTitle;
@property (nonatomic, copy) NSString *whiteDisplayBase;
@property (nonatomic, copy) NSString *blackDisplayBase;
@property (nonatomic, copy) NSString *whiteUserId;
@property (nonatomic, copy) NSString *blackUserId;
@property (nonatomic, assign) NSUInteger tvGameGeneration;
@end

@implementation CKWatchVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Watch");
        _selectedChannel = @"topRated";
        _tvPos = [[CKChessPosition alloc] init];
        _sanHistory = [NSMutableArray array];
        _fenHistory = [NSMutableArray array];
        _viewPly = -1;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.title = CKL(@"Lichess TV");

    _boardView = [[CKBoardView alloc] initWithFrame:CGRectZero];
    _boardView.interactive = NO;
    [self.view addSubview:_boardView];

    _inspectorPanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_inspectorPanel];

    _topColorBadge = [[UIImageView alloc] initWithFrame:CGRectZero];
    _topColorBadge.contentMode = UIViewContentModeScaleAspectFit;
    [self.view addSubview:_topColorBadge];

    _topFlagView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _topFlagView.contentMode = UIViewContentModeScaleAspectFit;
    _topFlagView.hidden = YES;
    [self.view addSubview:_topFlagView];

    _bottomColorBadge = [[UIImageView alloc] initWithFrame:CGRectZero];
    _bottomColorBadge.contentMode = UIViewContentModeScaleAspectFit;
    [self.view addSubview:_bottomColorBadge];

    _bottomFlagView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _bottomFlagView.contentMode = UIViewContentModeScaleAspectFit;
    _bottomFlagView.hidden = YES;
    [self.view addSubview:_bottomFlagView];

    _topPlayerLabel = [self makePlayerLabel];
    _bottomPlayerLabel = [self makePlayerLabel];
    _topPlayerLabel.userInteractionEnabled = YES;
    _bottomPlayerLabel.userInteractionEnabled = YES;
    [_topPlayerLabel addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(topPlayerTapped)]];
    [_bottomPlayerLabel addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bottomPlayerTapped)]];
    _topFlagView.userInteractionEnabled = YES;
    _bottomFlagView.userInteractionEnabled = YES;
    [_topFlagView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(topPlayerTapped)]];
    [_bottomFlagView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bottomPlayerTapped)]];
    [self.view addSubview:_topPlayerLabel];
    [self.view addSubview:_bottomPlayerLabel];

    _topClock = [[CKClockView alloc] initWithFrame:CGRectZero];
    _topClock.compactMode = YES;
    _bottomClock = [[CKClockView alloc] initWithFrame:CGRectZero];
    _bottomClock.compactMode = YES;
    [self.view addSubview:_topClock];
    [self.view addSubview:_bottomClock];

    _notationWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_inspectorPanel addSubview:_notationWell];

    _notationTable = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _notationTable.dataSource = self;
    _notationTable.delegate = self;
    _notationTable.backgroundColor = [UIColor clearColor];
    _notationTable.separatorStyle = UITableViewCellSeparatorStyleNone;
    [_notationWell addSubview:_notationTable];

    _loadingSpinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    _loadingSpinner.hidesWhenStopped = YES;
    [_loadingSpinner startAnimating];
    [_notationWell addSubview:_loadingSpinner];

    _loadingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _loadingLabel.backgroundColor = [UIColor clearColor];
    _loadingLabel.textAlignment = NSTextAlignmentCenter;
    _loadingLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.5];
    _loadingLabel.text = CKL(@"Connecting to Lichess TV...");
    [_notationWell addSubview:_loadingLabel];

    _prevBtn = [CKBrassButton buttonWithTitle:@"<" style:CKButtonStyleWalnut];
    [_prevBtn addTarget:self action:@selector(prevMoveTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_prevBtn];

    _nextBtn = [CKBrassButton buttonWithTitle:@">" style:CKButtonStyleWalnut];
    [_nextBtn addTarget:self action:@selector(nextMoveTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_nextBtn];

    _phoneMoveRibbon = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _phoneMoveRibbon.showsHorizontalScrollIndicator = NO;
    [self.view addSubview:_phoneMoveRibbon];

    _channelBtn = [CKBrassButton buttonWithTitle:[NSString stringWithFormat:@"%@: %@", CKL(@"Channel"), [CKThemeManager displayNameForTVChannel:_selectedChannel]] style:CKButtonStyleWalnut];
    [_channelBtn addTarget:self action:@selector(pickChannelTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_channelBtn];

    _flipBtn = [CKBrassButton buttonWithTitle:CKL(@"Flip") style:CKButtonStyleWalnut];
    [_flipBtn addTarget:self action:@selector(flipTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_flipBtn];

    [self updateColorBadges];
    [self applyTheme];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = YES;
    if (!_tvStream.isActive) {
        [self startTVStream];
    }
    [self startClockTimer];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = NO;
    [CKPlayerProfilePopup dismissInContainer:self.view];
    [self stopClockTimer];
    [_tvStream stop];
    _tvStream = nil;
}

- (void)dealloc {
    [self stopClockTimer];
    [_tvStream stop];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UILabel *)makePlayerLabel {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectZero];
    l.backgroundColor = [UIColor clearColor];
    l.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.5];
    l.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.75];
    l.shadowOffset = CGSizeMake(0, -1);
    l.adjustsFontSizeToFitWidth = YES;
    return l;
}

- (NSAttributedString *)attributedPlayerName:(NSString *)base title:(NSString *)title {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIFont *nameFont = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.5] ?: [UIFont boldSystemFontOfSize:13.5];
    NSMutableAttributedString *attr = [[NSMutableAttributedString alloc] init];
    if (title.length > 0) {
        UIColor *titleCol = [title isEqualToString:@"BOT"]
            ? [UIColor colorWithRed:0.74 green:0.48 blue:0.94 alpha:1.0]
            : [tm accentColor];
        NSAttributedString *tPart = [[NSAttributedString alloc] initWithString:[title stringByAppendingString:@" "]
                                                                    attributes:@{
                                                                        NSFontAttributeName: nameFont,
                                                                        NSForegroundColorAttributeName: titleCol
                                                                    }];
        [attr appendAttributedString:tPart];
    }
    NSAttributedString *nPart = [[NSAttributedString alloc] initWithString:(base ?: @"")
                                                                attributes:@{
                                                                    NSFontAttributeName: nameFont,
                                                                    NSForegroundColorAttributeName: [tm primaryTextColor]
                                                                }];
    [attr appendAttributedString:nPart];
    return attr;
}

- (void)refreshPlayerLabels {
    NSString *topBase = _boardView.flipped ? _whiteDisplayBase : _blackDisplayBase;
    NSString *botBase = _boardView.flipped ? _blackDisplayBase : _whiteDisplayBase;
    NSString *topTitle = _boardView.flipped ? _whiteTitle : _blackTitle;
    NSString *botTitle = _boardView.flipped ? _blackTitle : _whiteTitle;
    _topPlayerLabel.attributedText = [self attributedPlayerName:topBase title:topTitle];
    _bottomPlayerLabel.attributedText = [self attributedPlayerName:botBase title:botTitle];
}

- (void)updateFlagViews {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    NSString *topCode = _boardView.flipped ? _whiteFlagCode : _blackFlagCode;
    NSString *botCode = _boardView.flipped ? _blackFlagCode : _whiteFlagCode;
    _topFlagView.image = [tm flagImageForCountryCode:topCode];
    _topFlagView.hidden = (_topFlagView.image == nil);
    _bottomFlagView.image = [tm flagImageForCountryCode:botCode];
    _bottomFlagView.hidden = (_bottomFlagView.image == nil);
    [self.view setNeedsLayout];
}

- (void)updateColorBadges {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIImage *wImg = [tm uiIconNamed:@"king_white"];
    UIImage *bImg = [tm uiIconNamed:@"king_black"];
    _topColorBadge.image = _boardView.flipped ? wImg : bImg;
    _bottomColorBadge.image = _boardView.flipped ? bImg : wImg;
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    UIColor *pShadow = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    CGSize pOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    self.view.backgroundColor = [UIColor clearColor];
    _topPlayerLabel.textColor = [tm primaryTextColor];
    _topPlayerLabel.shadowColor = pShadow;
    _topPlayerLabel.shadowOffset = pOffset;
    _bottomPlayerLabel.textColor = [tm primaryTextColor];
    _bottomPlayerLabel.shadowColor = pShadow;
    _bottomPlayerLabel.shadowOffset = pOffset;
    _loadingLabel.textColor = [tm secondaryTextColor];
    _phoneMoveRibbon.backgroundColor = [tm notationPaperColor];
    [self updateColorBadges];
    [self refreshPlayerLabels];
    [_notationTable reloadData];
}

- (void)startTVStream {
    [_tvStream stop];
    _hasTVFeed = NO;
    [_loadingSpinner startAnimating];
    _loadingLabel.hidden = NO;
    __weak typeof(self) weakSelf = self;
    _tvStream = [[CKLichessAPI sharedAPI] streamTVChannel:_selectedChannel handler:^(NSDictionary *json) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf handleTVEvent:json];
        });
    } errorHandler:nil];
}

- (void)startClockTimer {
    [self stopClockTimer];
    _lastClockTick = [NSDate timeIntervalSinceReferenceDate];
    _clockTimer = [CKWeakTimerTarget timerWithTimeInterval:0.1 target:self selector:@selector(tickTVClocks) repeats:YES];
    [[NSRunLoop currentRunLoop] addTimer:_clockTimer forMode:NSRunLoopCommonModes];
}

- (void)stopClockTimer {
    [_clockTimer invalidate];
    _clockTimer = nil;
}

- (void)tickTVClocks {
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    double dt = now - _lastClockTick;
    _lastClockTick = now;
    if (!_hasTVClocks) return;

    if (_tvPos.sideToMove == 0) {
        _whiteClockSec = MAX(0.0, _whiteClockSec - dt);
    } else {
        _blackClockSec = MAX(0.0, _blackClockSec - dt);
    }
    [self syncClockViews];
}

- (void)syncClockViews {
    BOOL whiteTurn = (_tvPos.sideToMove == 0);
    _topClock.remainingSeconds = _boardView.flipped ? _whiteClockSec : _blackClockSec;
    _bottomClock.remainingSeconds = _boardView.flipped ? _blackClockSec : _whiteClockSec;
    _topClock.active = _hasTVClocks && (_boardView.flipped ? whiteTurn : !whiteTurn);
    _bottomClock.active = _hasTVClocks && (_boardView.flipped ? !whiteTurn : whiteTurn);
}

- (void)handleTVEvent:(NSDictionary *)json {
    NSString *t = json[@"t"];
    NSDictionary *d = json[@"d"];
    if (![d isKindOfClass:[NSDictionary class]]) return;

    if (!_hasTVFeed) {
        _hasTVFeed = YES;
        [_loadingSpinner stopAnimating];
        _loadingLabel.hidden = YES;
    }

    if ([t isEqualToString:@"featured"]) {
        [_sanHistory removeAllObjects];
        [_fenHistory removeAllObjects];
        _viewPly = -1;

        NSArray *players = d[@"players"];
        _whiteFlagCode = nil;
        _blackFlagCode = nil;
        _whiteTitle = nil;
        _blackTitle = nil;
        _whiteUserId = nil;
        _blackUserId = nil;
        _tvGameGeneration++;
        [self updateFlagViews];
        if (players.count == 2) {
            NSDictionary *w = players[0];
            NSDictionary *b = players[1];
            _whiteTitle = [w[@"user"][@"title"] isKindOfClass:[NSString class]] ? w[@"user"][@"title"] : nil;
            _blackTitle = [b[@"user"][@"title"] isKindOfClass:[NSString class]] ? b[@"user"][@"title"] : nil;
            _whiteDisplayBase = [NSString stringWithFormat:@"%@ (%@)", w[@"user"][@"name"] ?: CKL(@"White"), w[@"rating"] ?: @""];
            _blackDisplayBase = [NSString stringWithFormat:@"%@ (%@)", b[@"user"][@"name"] ?: CKL(@"Black"), b[@"rating"] ?: @""];
            [self refreshPlayerLabels];
            if (w[@"seconds"]) _whiteClockSec = [w[@"seconds"] doubleValue];
            if (b[@"seconds"]) _blackClockSec = [b[@"seconds"] doubleValue];
            _hasTVClocks = (w[@"seconds"] != nil || b[@"seconds"] != nil);
            _lastClockTick = [NSDate timeIntervalSinceReferenceDate];

            NSString *wId = [w[@"user"][@"id"] isKindOfClass:[NSString class]] ? w[@"user"][@"id"] : nil;
            NSString *bId = [b[@"user"][@"id"] isKindOfClass:[NSString class]] ? b[@"user"][@"id"] : nil;
            _whiteUserId = wId;
            _blackUserId = bId;
            NSMutableArray *ids = [NSMutableArray array];
            if (wId.length > 0) [ids addObject:wId];
            if (bId.length > 0) [ids addObject:bId];
            if (ids.count > 0) {
                NSUInteger gen = _tvGameGeneration;
                __weak typeof(self) weakSelf = self;
                [[CKLichessAPI sharedAPI] getUsersByIds:ids completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
                    __strong typeof(weakSelf) s = weakSelf;
                    if (!s || s.tvGameGeneration != gen || statusCode != 200 || ![jsonObject isKindOfClass:[NSArray class]]) return;
                    for (NSDictionary *u in (NSArray *)jsonObject) {
                        if (![u isKindOfClass:[NSDictionary class]]) continue;
                        NSString *uid = [u[@"id"] lowercaseString];
                        NSString *flag = [u[@"profile"] isKindOfClass:[NSDictionary class]] ? u[@"profile"][@"flag"] : nil;
                        NSString *uTitle = [u[@"title"] isKindOfClass:[NSString class]] ? u[@"title"] : nil;
                        if (wId && [uid isEqualToString:[wId lowercaseString]]) {
                            if (flag.length >= 2) s.whiteFlagCode = flag;
                            if (uTitle.length > 0) s.whiteTitle = uTitle;
                        }
                        if (bId && [uid isEqualToString:[bId lowercaseString]]) {
                            if (flag.length >= 2) s.blackFlagCode = flag;
                            if (uTitle.length > 0) s.blackTitle = uTitle;
                        }
                    }
                    [s refreshPlayerLabels];
                    [s updateFlagViews];
                }];
            }
        }
        NSString *fen = d[@"fen"];
        if (fen.length > 0) {
            [_tvPos setFEN:fen chess960:[_selectedChannel isEqualToString:@"chess960"]];
            [_fenHistory addObject:fen];
            [_boardView setLastMoveFrom:-1 to:-1];
            [_boardView setPosition:_tvPos animated:NO];
            [self syncClockViews];
            [_notationTable reloadData];
            [self refreshPhoneRibbon];
        }
    } else if ([t isEqualToString:@"fen"]) {
        NSString *fen = d[@"fen"];
        NSString *lm = d[@"lm"];
        if (fen.length > 0) {
            NSString *san = (lm.length >= 4) ? ([_tvPos sanForUCIMove:lm] ?: lm) : @"...";
            [_tvPos setFEN:fen chess960:[_selectedChannel isEqualToString:@"chess960"]];
            [_sanHistory addObject:san];
            [_fenHistory addObject:fen];

            if (_viewPly == -1) {
                if (lm.length >= 4) {
                    NSInteger f = [CKChessPosition squareFromName:[lm substringWithRange:NSMakeRange(0, 2)]];
                    NSInteger to = [CKChessPosition squareFromName:[lm substringWithRange:NSMakeRange(2, 2)]];
                    [_boardView setLastMoveFrom:f to:to];
                }
                [_boardView setPosition:_tvPos animated:YES];
            }
            if (d[@"wc"] != nil && d[@"bc"] != nil) {
                _whiteClockSec = [d[@"wc"] doubleValue];
                _blackClockSec = [d[@"bc"] doubleValue];
                _hasTVClocks = YES;
                _lastClockTick = [NSDate timeIntervalSinceReferenceDate];
                [self syncClockViews];
            }
            [_notationTable reloadData];
            [self refreshPhoneRibbon];
            NSInteger rows = (_sanHistory.count + 1) / 2;
            if (rows > 0 && _viewPly == -1) {
                [_notationTable scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:rows - 1 inSection:0]
                                      atScrollPosition:UITableViewScrollPositionBottom
                                              animated:YES];
            }
        }
    }
}

- (void)prevMoveTapped {
    if (_fenHistory.count == 0) return;
    if (_viewPly == -1) _viewPly = (NSInteger)_fenHistory.count - 1;
    if (_viewPly > 0) {
        --_viewPly;
        CKChessPosition *p = [[CKChessPosition alloc] initWithFEN:_fenHistory[_viewPly] chess960:[_selectedChannel isEqualToString:@"chess960"]];
        [_boardView setPosition:p animated:YES];
    }
}

- (void)nextMoveTapped {
    if (_viewPly == -1 || _fenHistory.count == 0) return;
    if (_viewPly + 1 < (NSInteger)_fenHistory.count) {
        ++_viewPly;
        CKChessPosition *p = [[CKChessPosition alloc] initWithFEN:_fenHistory[_viewPly] chess960:[_selectedChannel isEqualToString:@"chess960"]];
        [_boardView setPosition:p animated:YES];
        if (_viewPly == (NSInteger)_fenHistory.count - 1) _viewPly = -1;
    } else {
        _viewPly = -1;
    }
}

- (void)refreshPhoneRibbon {
    for (UIView *sub in _phoneMoveRibbon.subviews) [sub removeFromSuperview];
    CGFloat x = 6.0;
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIFont *ribbonFont = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.0];
    for (NSInteger i = 0; i < (NSInteger)_sanHistory.count; ++i) {
        NSString *txt = (i % 2 == 0)
            ? [NSString stringWithFormat:@"%ld.%@", (long)(i / 2 + 1), _sanHistory[i]]
            : _sanHistory[i];
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        [btn setTitle:txt forState:UIControlStateNormal];
        [btn setTitleColor:[tm notationTextColor] forState:UIControlStateNormal];
        btn.titleLabel.font = ribbonFont;
        btn.tag = i + 1;
        [btn addTarget:self action:@selector(ribbonMoveTapped:) forControlEvents:UIControlEventTouchUpInside];
        CGSize s = [txt sizeWithFont:ribbonFont];
        btn.frame = CGRectMake(x, 2, s.width + 10, 22);
        [_phoneMoveRibbon addSubview:btn];
        x += s.width + 12;
    }
    _phoneMoveRibbon.contentSize = CGSizeMake(x + 8, 26);
    if (x > _phoneMoveRibbon.bounds.size.width && _phoneMoveRibbon.bounds.size.width > 0) {
        [_phoneMoveRibbon setContentOffset:CGPointMake(x - _phoneMoveRibbon.bounds.size.width, 0) animated:YES];
    }
}

- (void)ribbonMoveTapped:(UIButton *)sender {
    NSInteger ply = sender.tag;
    if (ply < 0 || ply >= (NSInteger)_fenHistory.count) return;
    _viewPly = (ply == (NSInteger)_fenHistory.count - 1) ? -1 : ply;
    CKChessPosition *p = [[CKChessPosition alloc] initWithFEN:_fenHistory[ply] chess960:[_selectedChannel isEqualToString:@"chess960"]];
    [_boardView setPosition:p animated:YES];
}

- (void)pickChannelTapped {
    NSArray *channels = @[@"topRated", @"rapid", @"blitz", @"bullet", @"classical", @"chess960"];
    NSMutableArray *titles = [NSMutableArray array];
    for (NSString *ch in channels) {
        [titles addObject:[CKThemeManager displayNameForTVChannel:ch]];
    }
    [CKAlert showActionSheetWithTitle:CKL(@"TV Channel")
                               inView:self.view
                          cancelTitle:CKL(@"Cancel")
                     destructiveTitle:nil
                          otherTitles:titles
                           completion:^(NSInteger buttonIndex, BOOL isCancel, BOOL isDestructive) {
        if (!isCancel && buttonIndex >= 0 && buttonIndex < (NSInteger)channels.count) {
            self.selectedChannel = channels[buttonIndex];
            [self.channelBtn setTitle:[NSString stringWithFormat:@"%@: %@", CKL(@"Channel"), titles[buttonIndex]] forState:UIControlStateNormal];
            [self startTVStream];
        }
    }];
}

- (void)topPlayerTapped {
    BOOL flipped = _boardView.flipped;
    NSString *uid = flipped ? _whiteUserId : _blackUserId;
    NSString *t = flipped ? _whiteTitle : _blackTitle;
    NSString *f = flipped ? _whiteFlagCode : _blackFlagCode;
    if (uid.length > 0) {
        [CKPlayerProfilePopup showForUsername:uid title:t flagCode:f fromView:_topPlayerLabel inContainer:self.view];
    }
}

- (void)bottomPlayerTapped {
    BOOL flipped = _boardView.flipped;
    NSString *uid = flipped ? _blackUserId : _whiteUserId;
    NSString *t = flipped ? _blackTitle : _whiteTitle;
    NSString *f = flipped ? _blackFlagCode : _whiteFlagCode;
    if (uid.length > 0) {
        [CKPlayerProfilePopup showForUsername:uid title:t flagCode:f fromView:_bottomPlayerLabel inContainer:self.view];
    }
}

- (void)flipTapped {
    _boardView.flipped = !_boardView.flipped;
    [self refreshPlayerLabels];
    [self updateColorBadges];
    [self updateFlagViews];
    [self syncClockViews];
}

#pragma mark - TableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (_sanHistory.count + 1) / 2;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 26.0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"NCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"NCell"];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:12.5]
            ?: [UIFont fontWithName:@"CourierNewPS-BoldMT" size:12.5]
            ?: [UIFont boldSystemFontOfSize:12.5];
    }
    cell.backgroundColor = (indexPath.row % 2 == 0) ? [tm notationPaperColor] : [tm notationAltRowColor];
    cell.textLabel.textColor = [tm notationTextColor];
    NSInteger wIdx = indexPath.row * 2;
    NSInteger bIdx = wIdx + 1;
    NSString *wSan = (wIdx < (NSInteger)_sanHistory.count) ? _sanHistory[wIdx] : @"";
    NSString *bSan = (bIdx < (NSInteger)_sanHistory.count) ? _sanHistory[bIdx] : @"";
    cell.textLabel.text = [NSString stringWithFormat:@"%2ld. %-8@ %@", (long)(indexPath.row + 1), wSan, bSan];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

#pragma mark - Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
    BOOL isLandscape = (sz.width > sz.height);

    if (isLandscape) {
        _phoneMoveRibbon.hidden = YES;
        _prevBtn.hidden = NO;
        _nextBtn.hidden = NO;

        CGFloat margin = isPad ? 12.0 : 8.0;
        CGFloat boardSz = MAX(100.0, sz.height - margin * 2.0);
        _boardView.frame = CGRectMake(margin, margin, boardSz, boardSz);
        CGFloat rx = margin + boardSz + (isPad ? 14.0 : 10.0);
        CGFloat rw = MAX(120.0, sz.width - rx - margin);

        CGFloat plateH = isPad ? 32.0 : 28.0;
        CGFloat clkW = isPad ? 90.0 : 76.0;

        // Top player aligned with top of board
        _topColorBadge.frame = CGRectMake(rx, margin + (plateH - 18.0) * 0.5, 18, 18);
        CGFloat topFlagW = _topFlagView.hidden ? 0.0 : 26.0;
        _topFlagView.frame = CGRectMake(rx + 22, margin + (plateH - 14.0) * 0.5, 22, 14);
        _topPlayerLabel.frame = CGRectMake(rx + 22 + topFlagW, margin, MAX(40.0, rw - clkW - 26 - topFlagW), plateH);
        _topClock.frame = CGRectMake(rx + rw - clkW, margin, clkW, plateH);

        // Bottom player aligned with bottom of board
        CGFloat botY = margin + boardSz - plateH;
        _bottomColorBadge.frame = CGRectMake(rx, botY + (plateH - 18.0) * 0.5, 18, 18);
        CGFloat botFlagW = _bottomFlagView.hidden ? 0.0 : 26.0;
        _bottomFlagView.frame = CGRectMake(rx + 22, botY + (plateH - 14.0) * 0.5, 22, 14);
        _bottomPlayerLabel.frame = CGRectMake(rx + 22 + botFlagW, botY, MAX(40.0, rw - clkW - 26 - botFlagW), plateH);
        _bottomClock.frame = CGRectMake(rx + rw - clkW, botY, clkW, plateH);

        // Controls row cleanly above bottom player plate (never overlaps!)
        CGFloat ctrlH = isPad ? 36.0 : 30.0;
        CGFloat ctrlY = botY - ctrlH - 6.0;
        CGFloat stepW = isPad ? 38.0 : 30.0;
        CGFloat flipW = isPad ? 62.0 : 48.0;
        CGFloat gap = 5.0;
        _prevBtn.frame = CGRectMake(rx, ctrlY, stepW, ctrlH);
        _nextBtn.frame = CGRectMake(rx + stepW + gap, ctrlY, stepW, ctrlH);
        CGFloat chX = rx + (stepW + gap) * 2.0;
        CGFloat chW = MAX(56.0, rw - (stepW + gap) * 2.0 - flipW - gap);
        _channelBtn.frame = CGRectMake(chX, ctrlY, chW, ctrlH);
        _flipBtn.frame = CGRectMake(rx + rw - flipW, ctrlY, flipW, ctrlH);

        // Notation inspector panel strictly between top player plate and controls row
        CGFloat midY = margin + plateH + 6.0;
        CGFloat midH = ctrlY - midY - 6.0;
        if (midH >= 44.0) {
            _inspectorPanel.hidden = NO;
            _inspectorPanel.frame = CGRectMake(rx, midY, rw, midH);
            CGFloat inset = isPad ? 10.0 : 6.0;
            _notationWell.frame = CGRectMake(inset, inset, MAX(0, rw - inset * 2.0), MAX(0, midH - inset * 2.0));
            _notationTable.frame = CGRectInset(_notationWell.bounds, 4, 4);
            _loadingSpinner.center = CGPointMake(_notationWell.bounds.size.width * 0.5, _notationWell.bounds.size.height * 0.42);
            _loadingLabel.frame = CGRectMake(8, _loadingSpinner.center.y + 16, MAX(0, _notationWell.bounds.size.width - 16), 20);
        } else {
            _inspectorPanel.hidden = YES;
        }
    } else {
        _inspectorPanel.hidden = YES;
        _prevBtn.hidden = YES;
        _nextBtn.hidden = YES;
        _phoneMoveRibbon.hidden = NO;

        CGFloat topY = 6.0;
        CGFloat ribbonH = 26.0;
        CGFloat ctrlH = 36.0;
        CGFloat boardSz = MIN(sz.width, sz.height - topY - 114.0 - ribbonH);
        CGFloat bx = (sz.width - boardSz) * 0.5;
        CGFloat topFlagW = _topFlagView.hidden ? 0.0 : 26.0;
        _topColorBadge.frame = CGRectMake(8, topY + 6, 18, 18);
        _topFlagView.frame = CGRectMake(30, topY + 8, 22, 14);
        _topPlayerLabel.frame = CGRectMake(30 + topFlagW, topY, sz.width - 126 - topFlagW, 30);
        _topClock.frame = CGRectMake(sz.width - 92, topY, 84, 30);

        _boardView.frame = CGRectMake(bx, topY + 34, boardSz, boardSz);

        CGFloat botFlagW = _bottomFlagView.hidden ? 0.0 : 26.0;
        _bottomColorBadge.frame = CGRectMake(8, topY + 44 + boardSz, 18, 18);
        _bottomFlagView.frame = CGRectMake(30, topY + 46 + boardSz, 22, 14);
        _bottomPlayerLabel.frame = CGRectMake(30 + botFlagW, topY + 38 + boardSz, sz.width - 126 - botFlagW, 30);
        _bottomClock.frame = CGRectMake(sz.width - 92, topY + 38 + boardSz, 84, 30);

        _phoneMoveRibbon.frame = CGRectMake(0, topY + 70 + boardSz, sz.width, ribbonH);
        _channelBtn.frame = CGRectMake(8, topY + 74 + boardSz + ribbonH, sz.width - 84, ctrlH);
        _flipBtn.frame = CGRectMake(sz.width - 70, topY + 74 + boardSz + ribbonH, 62, ctrlH);
    }
}

@end
