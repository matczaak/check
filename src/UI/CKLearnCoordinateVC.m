#import "CKLearnCoordinateVC.h"
#import "CKBoardView.h"
#import "CKLearnCatalog.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKSoundManager.h"
#import "CKRootContainerVC.h"

@interface CKLearnCoordinateVC () <CKBoardViewDelegate>
@property (nonatomic, strong) CKBoardView *boardView;
@property (nonatomic, strong) CKLeatherPanel *hudPanel;
@property (nonatomic, strong) UILabel *targetTitleLabel;
@property (nonatomic, strong) CKRecessedWellView *targetWell;
@property (nonatomic, strong) UILabel *targetSquareLabel;
@property (nonatomic, strong) UILabel *nextSquareLabel;
@property (nonatomic, strong) UIView *timerTrackView;
@property (nonatomic, strong) UIView *timerFillView;
@property (nonatomic, strong) UILabel *statsLabel;
@property (nonatomic, strong) UILabel *bestLabel;
@property (nonatomic, strong) UISegmentedControl *sideSegment;
@property (nonatomic, strong) UILabel *hideCoordsLabel;
@property (nonatomic, strong) UISwitch *hideCoordsSwitch;
@property (nonatomic, strong) CKBrassButton *startBtn;

@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) double timeRemaining;
@property (nonatomic, assign) NSInteger score;
@property (nonatomic, assign) NSInteger attempts;
@property (nonatomic, assign) NSInteger streak;
@property (nonatomic, assign) NSInteger targetSquare;
@property (nonatomic, assign) NSInteger nextSquare;
@property (nonatomic, strong) NSTimer *timer;
@end

@implementation CKLearnCoordinateVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Coordinate Trainer");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Coordinate Trainer");

    _boardView = [[CKBoardView alloc] initWithFrame:CGRectZero];
    _boardView.delegate = self;
    _boardView.interactive = NO;
    _boardView.allowPremoves = NO;
    _boardView.hideCoordinatesOverride = YES;
    _boardView.position = [[CKChessPosition alloc] init];
    [self.view addSubview:_boardView];

    _hudPanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_hudPanel];

    _targetTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _targetTitleLabel.backgroundColor = [UIColor clearColor];
    _targetTitleLabel.textAlignment = NSTextAlignmentCenter;
    _targetTitleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:15.0];
    _targetTitleLabel.text = CKL(@"Tap the Square on the Board");
    [_hudPanel addSubview:_targetTitleLabel];

    _targetWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_hudPanel addSubview:_targetWell];

    _targetSquareLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _targetSquareLabel.backgroundColor = [UIColor clearColor];
    _targetSquareLabel.textAlignment = NSTextAlignmentCenter;
    _targetSquareLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:42.0] ?: [UIFont boldSystemFontOfSize:42.0];
    _targetSquareLabel.text = @"e4";
    [_targetWell addSubview:_targetSquareLabel];

    _nextSquareLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _nextSquareLabel.backgroundColor = [UIColor clearColor];
    _nextSquareLabel.textAlignment = NSTextAlignmentCenter;
    _nextSquareLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:12.0] ?: [UIFont boldSystemFontOfSize:12.0];
    _nextSquareLabel.text = CKL(@"30-Second Vision Sprint");
    [_targetWell addSubview:_nextSquareLabel];

    _timerTrackView = [[UIView alloc] initWithFrame:CGRectZero];
    _timerTrackView.layer.cornerRadius = 4.0;
    _timerTrackView.clipsToBounds = YES;
    [_hudPanel addSubview:_timerTrackView];

    _timerFillView = [[UIView alloc] initWithFrame:CGRectZero];
    [_timerTrackView addSubview:_timerFillView];

    _statsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _statsLabel.backgroundColor = [UIColor clearColor];
    _statsLabel.textAlignment = NSTextAlignmentCenter;
    _statsLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:13.0] ?: [UIFont boldSystemFontOfSize:13.0];
    [_hudPanel addSubview:_statsLabel];

    _bestLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _bestLabel.backgroundColor = [UIColor clearColor];
    _bestLabel.textAlignment = NSTextAlignmentCenter;
    _bestLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.5];
    [_hudPanel addSubview:_bestLabel];

    _sideSegment = [[UISegmentedControl alloc] initWithItems:@[CKL(@"White"), CKL(@"Black"), CKL(@"Random")]];
    _sideSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    _sideSegment.selectedSegmentIndex = 0;
    [_sideSegment addTarget:self action:@selector(sideChanged) forControlEvents:UIControlEventValueChanged];
    [_hudPanel addSubview:_sideSegment];

    _hideCoordsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _hideCoordsLabel.backgroundColor = [UIColor clearColor];
    _hideCoordsLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:13.0];
    _hideCoordsLabel.text = CKL(@"Hide Coordinates");
    [_hudPanel addSubview:_hideCoordsLabel];

    _hideCoordsSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    _hideCoordsSwitch.on = YES;
    [_hideCoordsSwitch addTarget:self action:@selector(hideCoordsChanged) forControlEvents:UIControlEventValueChanged];
    [_hudPanel addSubview:_hideCoordsSwitch];

    _startBtn = [CKBrassButton buttonWithTitle:CKL(@"Start 30s Sprint") style:CKButtonStyleBrass];
    [_startBtn addTarget:self action:@selector(startTapped) forControlEvents:UIControlEventTouchUpInside];
    [_hudPanel addSubview:_startBtn];

    _timeRemaining = 30.0;
    _targetSquare = 28; // e4
    _nextSquare = 35;   // d5
    [self refreshStatsUI];
    [self applyTheme];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = YES;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_timer invalidate];
    _timer = nil;
    _running = NO;
    [UIApplication sharedApplication].idleTimerDisabled = NO;
}

- (void)dealloc {
    [_timer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    self.view.backgroundColor = [UIColor clearColor];
    _targetTitleLabel.textColor = [tm primaryTextColor];
    _targetTitleLabel.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    _targetTitleLabel.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    _targetSquareLabel.textColor = [tm accentColor];
    _nextSquareLabel.textColor = [tm secondaryTextColor];
    _timerTrackView.backgroundColor = light ? [UIColor colorWithWhite:0.0 alpha:0.12] : [UIColor colorWithWhite:0.0 alpha:0.35];
    _timerFillView.backgroundColor = [tm accentColor];
    _statsLabel.textColor = [tm primaryTextColor];
    _bestLabel.textColor = [tm secondaryTextColor];
    _hideCoordsLabel.textColor = [tm secondaryTextColor];
    _sideSegment.tintColor = [tm accentDarkColor];
}

- (void)sideChanged {
    if (_sideSegment.selectedSegmentIndex == 0) _boardView.flipped = NO;
    else if (_sideSegment.selectedSegmentIndex == 1) _boardView.flipped = YES;
    else _boardView.flipped = (arc4random_uniform(2) == 1);
}

- (void)hideCoordsChanged {
    _boardView.hideCoordinatesOverride = _hideCoordsSwitch.on;
}

- (NSInteger)randomSquareExcluding:(NSInteger)exclude {
    NSInteger sq = (NSInteger)arc4random_uniform(64);
    if (sq == exclude) sq = (sq + 17) % 64;
    return sq;
}

- (void)startTapped {
    if (_running) {
        [self finishSprint:NO];
        return;
    }
    [self sideChanged];
    _running = YES;
    _timeRemaining = 30.0;
    _score = 0;
    _attempts = 0;
    _streak = 0;
    _targetSquare = [self randomSquareExcluding:-1];
    _nextSquare = [self randomSquareExcluding:_targetSquare];
    [_boardView clearAnnotations];
    _targetSquareLabel.text = [CKLearnCatalog algebraicFromSquareIndex:_targetSquare];
    _nextSquareLabel.text = [NSString stringWithFormat:CKL(@"Next: %@"), [CKLearnCatalog algebraicFromSquareIndex:_nextSquare]];
    [_startBtn setTitle:CKL(@"Stop Sprint") forState:UIControlStateNormal];
    _startBtn.brassStyle = CKButtonStyleCrimson;
    [self refreshStatsUI];

    [_timer invalidate];
    _timer = [CKWeakTimerTarget scheduledTimerWithTimeInterval:0.1 target:self selector:@selector(tickTimer) repeats:YES];
}

- (void)tickTimer {
    if (!_running) return;
    _timeRemaining = MAX(0.0, _timeRemaining - 0.1);
    [self refreshStatsUI];
    if (_timeRemaining <= 0.0) {
        [self finishSprint:YES];
    }
}

- (void)finishSprint:(BOOL)completed {
    [_timer invalidate];
    _timer = nil;
    _running = NO;
    [_startBtn setTitle:CKL(@"Start 30s Sprint") forState:UIControlStateNormal];
    _startBtn.brassStyle = CKButtonStyleBrass;

    if (completed) {
        BOOL newBest = (_score > [CKLearnCatalog bestCoordinateScore]);
        [CKLearnCatalog saveBestCoordinateScore:_score];
        [[CKSoundManager sharedManager] playSound:CKSoundGameOver];
        NSInteger acc = (_attempts > 0) ? (NSInteger)round((100.0 * _score) / _attempts) : 0;
        _nextSquareLabel.text = newBest
            ? [NSString stringWithFormat:CKL(@"NEW RECORD! Score %ld (%ld%% acc)"), (long)_score, (long)acc]
            : [NSString stringWithFormat:CKL(@"Time's up! Score %ld (%ld%% acc)"), (long)_score, (long)acc];
    } else {
        _nextSquareLabel.text = CKL(@"Sprint stopped — ready to go again");
    }
    [self refreshStatsUI];
}

- (void)refreshStatsUI {
    NSInteger acc = (_attempts > 0) ? (NSInteger)round((100.0 * _score) / _attempts) : 100;
    _statsLabel.text = [NSString stringWithFormat:CKL(@"Score: %ld   •   Streak: %ld   •   %ld%%"), (long)_score, (long)_streak, (long)acc];
    _bestLabel.text = [NSString stringWithFormat:CKL(@"Personal Best: %ld   •   Time: %.1fs"),
                       (long)[CKLearnCatalog bestCoordinateScore], _timeRemaining];

    CGFloat frac = MAX(0.0, MIN(1.0, _timeRemaining / 30.0));
    CGRect tr = _timerTrackView.bounds;
    _timerFillView.frame = CGRectMake(0, 0, tr.size.width * frac, tr.size.height);
    if (_timeRemaining < 6.0 && _running) {
        _timerFillView.backgroundColor = [UIColor colorWithRed:0.85 green:0.25 blue:0.20 alpha:1.0];
    } else {
        _timerFillView.backgroundColor = [[CKThemeManager sharedManager] accentColor];
    }
}

- (void)boardView:(CKBoardView *)boardView didTapSquare:(NSInteger)square {
    if (!_running) {
        [self startTapped];
        return;
    }
    _attempts++;
    if (square == _targetSquare) {
        _score++;
        _streak++;
        [_boardView setAnnotations:@[[CKBoardAnnotation circleAt:square color:CKAnnotationGreen]]];
        [[CKSoundManager sharedManager] playSound:CKSoundMove];
        _targetSquare = _nextSquare;
        _nextSquare = [self randomSquareExcluding:_targetSquare];
        _targetSquareLabel.text = [CKLearnCatalog algebraicFromSquareIndex:_targetSquare];
        _nextSquareLabel.text = [NSString stringWithFormat:CKL(@"Next: %@"), [CKLearnCatalog algebraicFromSquareIndex:_nextSquare]];
    } else {
        _streak = 0;
        [_boardView setAnnotations:@[
            [CKBoardAnnotation circleAt:square color:CKAnnotationRed],
            [CKBoardAnnotation circleAt:_targetSquare color:CKAnnotationGreen]
        ]];
        _nextSquareLabel.text = [NSString stringWithFormat:CKL(@"Tapped %@ — find %@"),
                                 [CKLearnCatalog algebraicFromSquareIndex:square],
                                 [CKLearnCatalog algebraicFromSquareIndex:_targetSquare]];
    }
    [self refreshStatsUI];
}

#pragma mark - Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
    BOOL isLandscape = (sz.width > sz.height);
    CGFloat pad = isPad ? 14.0 : 10.0;

    if (isLandscape) {
        CGFloat boardSz = MIN(sz.height - pad * 2, sz.width * 0.56);
        CGFloat by = floor((sz.height - boardSz) * 0.5);
        _boardView.frame = CGRectMake(pad, by, boardSz, boardSz);

        CGFloat px = pad * 2 + boardSz;
        CGFloat pw = sz.width - px - pad;
        _hudPanel.frame = CGRectMake(px, by, pw, boardSz);
        [self layoutHUDInsideSize:CGSizeMake(pw, boardSz)];
    } else {
        CGFloat boardSz = MIN(sz.width - pad * 2, sz.height * 0.54);
        CGFloat bx = floor((sz.width - boardSz) * 0.5);
        _boardView.frame = CGRectMake(bx, pad, boardSz, boardSz);

        CGFloat py = pad + boardSz + 10.0;
        CGFloat pw = sz.width - pad * 2;
        CGFloat ph = MAX(200.0, sz.height - py - pad);
        _hudPanel.frame = CGRectMake(pad, py, pw, ph);
        [self layoutHUDInsideSize:CGSizeMake(pw, ph)];
    }
    [self refreshStatsUI];
}

- (void)layoutHUDInsideSize:(CGSize)s {
    CGFloat m = 12.0;
    CGFloat w = s.width - m * 2;
    BOOL compact = (s.height < 260.0);

    _targetTitleLabel.frame = CGRectMake(m, 8, w, 20);
    CGFloat wellH = compact ? 64.0 : 96.0;
    _targetWell.frame = CGRectMake(m, 32, w, wellH);
    _targetSquareLabel.frame = CGRectMake(8, 2, w - 16, wellH - 22);
    _nextSquareLabel.frame = CGRectMake(8, wellH - 22, w - 16, 18);

    CGFloat y = 32 + wellH + 8;
    _timerTrackView.frame = CGRectMake(m, y, w, 8);
    y += 14;
    _statsLabel.frame = CGRectMake(m, y, w, 18);
    y += 20;
    _bestLabel.frame = CGRectMake(m, y, w, 16);
    y += 22;

    if (!compact) {
        _sideSegment.frame = CGRectMake(m, y, w, 28);
        y += 36;
        _hideCoordsLabel.frame = CGRectMake(m, y, w - 90, 27);
        _hideCoordsSwitch.frame = CGRectMake(s.width - m - 79, y, 79, 27);
    } else {
        _sideSegment.frame = CGRectMake(m, y, w * 0.55, 26);
        _hideCoordsLabel.frame = CGRectZero;
        _hideCoordsSwitch.frame = CGRectMake(s.width - m - 79, y, 79, 27);
    }

    CGFloat btnH = compact ? 36.0 : 42.0;
    _startBtn.frame = CGRectMake(m, s.height - m - btnH, w, btnH);
}

@end
