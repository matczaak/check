#import "CKPuzzlesVC.h"
#import "CKBoardView.h"
#import "CKThemeManager.h"
#import "CKSoundManager.h"
#import "CKChromeControls.h"
#import "CKLichessAPI.h"
#import "CKDatabase.h"
#import "CKAuthManager.h"
#import "CKChessBridge.h"

@interface CKPuzzlesVC () <CKBoardViewDelegate>
@property (nonatomic, strong) CKBoardView *boardView;
@property (nonatomic, strong) CKLeatherPanel *infoPanel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UIView *controlsBar;
@property (nonatomic, strong) CKBrassButton *dailyBtn;
@property (nonatomic, strong) CKBrassButton *themeBtn;
@property (nonatomic, strong) CKBrassButton *retryBtn;
@property (nonatomic, strong) CKBrassButton *hintBtn;
@property (nonatomic, strong) CKBrassButton *nextBtn;

@property (nonatomic, copy) NSString *currentAngle;
@property (nonatomic, copy) NSString *currentDifficulty;
@property (nonatomic, strong) NSMutableArray *puzzleQueue;
@property (nonatomic, strong) NSDictionary *currentPuzzle;
@property (nonatomic, strong) NSArray *solutionMoves;
@property (nonatomic, assign) NSInteger solutionIndex;
@property (nonatomic, assign) BOOL puzzleFailed;
@property (nonatomic, assign) BOOL puzzleSolved;
@property (nonatomic, assign) NSUInteger puzzleGeneration;
@property (nonatomic, strong) CKChessPosition *position;
@end

@implementation CKPuzzlesVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Puzzles");
        _currentAngle = @"mix";
        _currentDifficulty = @"normal";
        _puzzleQueue = [NSMutableArray array];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Puzzles");

    _boardView = [[CKBoardView alloc] initWithFrame:CGRectZero];
    _boardView.delegate = self;
    _boardView.allowPremoves = NO;
    [self.view addSubview:_boardView];

    _infoPanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_infoPanel];

    _statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _statusLabel.backgroundColor = [UIColor clearColor];
    _statusLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:16.0];
    _statusLabel.text = CKL(@"Loading puzzle...");
    [_infoPanel addSubview:_statusLabel];

    _metaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _metaLabel.backgroundColor = [UIColor clearColor];
    _metaLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.0];
    _metaLabel.numberOfLines = 2;
    [_infoPanel addSubview:_metaLabel];

    _controlsBar = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_controlsBar];

    _dailyBtn = [CKBrassButton buttonWithTitle:CKL(@"Daily") style:CKButtonStyleWalnut];
    [_dailyBtn addTarget:self action:@selector(loadDailyPuzzle) forControlEvents:UIControlEventTouchUpInside];
    [_controlsBar addSubview:_dailyBtn];

    _themeBtn = [CKBrassButton buttonWithTitle:CKL(@"Theme") style:CKButtonStyleWalnut];
    [_themeBtn addTarget:self action:@selector(pickThemeTapped) forControlEvents:UIControlEventTouchUpInside];
    [_controlsBar addSubview:_themeBtn];

    _retryBtn = [CKBrassButton buttonWithTitle:CKL(@"Retry") style:CKButtonStyleWalnut];
    [_retryBtn addTarget:self action:@selector(retryTapped) forControlEvents:UIControlEventTouchUpInside];
    [_controlsBar addSubview:_retryBtn];

    _hintBtn = [CKBrassButton buttonWithTitle:CKL(@"Hint") style:CKButtonStyleWalnut];
    [_hintBtn addTarget:self action:@selector(hintTapped) forControlEvents:UIControlEventTouchUpInside];
    [_controlsBar addSubview:_hintBtn];

    _nextBtn = [CKBrassButton buttonWithTitle:CKL(@"Next") style:CKButtonStyleBrass];
    [_nextBtn addTarget:self action:@selector(loadNextPuzzle) forControlEvents:UIControlEventTouchUpInside];
    [_controlsBar addSubview:_nextBtn];

    [self applyTheme];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];

    [self flushPendingSubmissions];
    [self loadDailyPuzzle];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [UIColor clearColor];
    _statusLabel.textColor = [tm primaryTextColor];
    _metaLabel.textColor = [tm secondaryTextColor];
}

#pragma mark - Fetching & Offline Cache

- (void)flushPendingSubmissions {
    if (![[CKAuthManager sharedManager] isSignedIn]) return;
    NSArray *pending = [[CKDatabase sharedDatabase] pendingPuzzleSubmissionsForAngle:_currentAngle];
    if (pending.count == 0) return;

    NSMutableArray *ids = [NSMutableArray array];
    NSMutableArray *deduped = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for (NSDictionary *d in pending) {
        NSString *pid = d[@"id"];
        if (pid && ![seen containsObject:pid]) {
            [seen addObject:pid];
            [ids addObject:pid];
            [deduped addObject:d];
        }
    }
    if (deduped.count == 0) return;

    [[CKLichessAPI sharedAPI] submitPuzzleBatchAngle:_currentAngle solutions:deduped completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        if (statusCode >= 200 && statusCode < 300) {
            [[CKDatabase sharedDatabase] clearPendingPuzzleSubmissions:ids];
        }
    }];
}

- (void)loadDailyPuzzle {
    _statusLabel.text = CKL(@"Loading Daily Puzzle...");
    [[CKLichessAPI sharedAPI] getDailyPuzzleWithCompletion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
            [self startPuzzlePayload:(NSDictionary *)jsonObject];
        } else {
            [self loadNextPuzzle];
        }
    }];
}

- (void)loadNextPuzzle {
    if (_puzzleQueue.count > 0) {
        NSDictionary *next = _puzzleQueue[0];
        [_puzzleQueue removeObjectAtIndex:0];
        [self startPuzzlePayload:next];
        if (_puzzleQueue.count < 4) [self prefetchBatch];
        return;
    }

    NSArray *cached = [[CKDatabase sharedDatabase] unsolvedPuzzlesForAngle:_currentAngle limit:15];
    if (cached.count > 0) {
        [_puzzleQueue addObjectsFromArray:cached];
        [self loadNextPuzzle];
        return;
    }

    _statusLabel.text = CKL(@"Fetching puzzle batch...");
    [self prefetchBatchAndStart:YES];
}

- (void)prefetchBatch {
    [self prefetchBatchAndStart:NO];
}

- (void)prefetchBatchAndStart:(BOOL)startImmediately {
    [[CKLichessAPI sharedAPI] getPuzzleBatchAngle:_currentAngle count:15 difficulty:_currentDifficulty completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
            NSArray *puzzles = jsonObject[@"puzzles"];
            if ([puzzles isKindOfClass:[NSArray class]] && puzzles.count > 0) {
                [[CKDatabase sharedDatabase] savePuzzleBatch:puzzles angle:self.currentAngle];
                [self.puzzleQueue addObjectsFromArray:puzzles];
                if (startImmediately) [self loadNextPuzzle];
                return;
            }
        }
        if (startImmediately) {
            self.statusLabel.text = CKL(@"Offline — No cached puzzles");
            self.metaLabel.text = CKL(@"Connect to Wi-Fi once to prefetch rated puzzle batches.");
        }
    }];
}

#pragma mark - Puzzle Execution

- (void)startPuzzlePayload:(NSDictionary *)payload {
    if (![payload isKindOfClass:[NSDictionary class]]) return;
    NSDictionary *p = payload[@"puzzle"];
    NSDictionary *g = payload[@"game"];
    if (![p isKindOfClass:[NSDictionary class]] || ![g isKindOfClass:[NSDictionary class]]) return;

    _puzzleGeneration++;
    _currentPuzzle = payload;
    _solutionMoves = [p[@"solution"] isKindOfClass:[NSArray class]] ? p[@"solution"] : @[];
    _solutionIndex = 0;
    _puzzleFailed = NO;
    _puzzleSolved = NO;
    [_boardView clearAnnotations];

    NSString *pgn = g[@"pgn"] ?: @"";
    NSInteger initialPly = [p[@"initialPly"] integerValue];
    CKPGNParseResult *parsed = [CKChessPosition parsePGN:pgn];

    _position = [[CKChessPosition alloc] initWithFEN:parsed.initialFEN chess960:parsed.isChess960];
    CKPGNMoveNode *node = parsed.rootNode.children.count > 0 ? parsed.rootNode.children[0] : nil;
    CKPGNMoveNode *setupNode = nil;
    NSInteger ply = 0;
    while (node && ply <= initialPly) {
        if (ply < initialPly) {
            [_position makeUCIMove:node.uci];
        } else {
            setupNode = node;
        }
        node = node.children.count > 0 ? node.children[0] : nil;
        ++ply;
    }

    if (setupNode) {
        NSInteger fromSq = -1, toSq = -1;
        for (CKMoveObj *m in [_position legalMoves]) {
            if ([m.uci isEqualToString:setupNode.uci]) {
                fromSq = m.fromSquare;
                toSq = m.displayToSquare;
                break;
            }
        }
        [_position makeUCIMove:setupNode.uci];
        [_boardView setLastMoveFrom:fromSq to:toSq];
    } else {
        [_boardView setLastMoveFrom:-1 to:-1];
    }

    NSInteger playerColor = _position.sideToMove;
    _boardView.flipped = (playerColor == 1);
    _boardView.allowedColor = playerColor;
    _boardView.interactive = YES;
    _boardView.position = _position;

    NSInteger rating = [p[@"rating"] integerValue];
    NSArray *themes = p[@"themes"] ?: @[];
    NSMutableArray *prettyThemes = [NSMutableArray arrayWithCapacity:themes.count];
    for (NSString *t in themes) {
        [prettyThemes addObject:[CKThemeManager displayNameForPuzzleTheme:t]];
    }
    _statusLabel.text = (playerColor == 0) ? CKL(@"Your turn (White)") : CKL(@"Your turn (Black)");
    _metaLabel.text = [NSString stringWithFormat:CKL(@"Rating %ld • %@"), (long)rating, [prettyThemes componentsJoinedByString:@", "]];
}

- (void)boardView:(CKBoardView *)boardView didAttemptMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar {
    if (_puzzleSolved || _solutionIndex >= (NSInteger)_solutionMoves.count) return;
    NSString *uci = [_position resolveLegalUCIMoveFrom:fromSq to:toSq promotion:promoChar];
    if (!uci) return;

    NSString *expected = _solutionMoves[_solutionIndex];
    if ([uci isEqualToString:expected]) {
        [_boardView clearAnnotations];
        [_position makeUCIMove:uci];
        [_boardView setLastMoveFrom:fromSq to:toSq];
        [_boardView setPosition:_position animated:YES];
        [[CKSoundManager sharedManager] playSound:CKSoundMove];
        ++_solutionIndex;

        if (_solutionIndex >= (NSInteger)_solutionMoves.count) {
            [self completePuzzleWin:YES];
        } else {
            // Play opponent's forced reply after short beat; freeze input during delay
            _boardView.interactive = NO;
            NSUInteger gen = _puzzleGeneration;
            __weak typeof(self) weakSelf = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.28 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                __strong typeof(weakSelf) s = weakSelf;
                if (!s || s.puzzleGeneration != gen) return;
                if (s.solutionIndex < (NSInteger)s.solutionMoves.count) {
                    NSString *reply = s.solutionMoves[s.solutionIndex];
                    NSInteger rf = [CKChessPosition squareFromName:[reply substringWithRange:NSMakeRange(0, 2)]];
                    NSInteger rt = [CKChessPosition squareFromName:[reply substringWithRange:NSMakeRange(2, 2)]];
                    [s.position makeUCIMove:reply];
                    [s.boardView setLastMoveFrom:rf to:rt];
                    [s.boardView setPosition:s.position animated:YES];
                    [[CKSoundManager sharedManager] playSound:CKSoundMove];
                    ++s.solutionIndex;
                    if (s.solutionIndex >= (NSInteger)s.solutionMoves.count) {
                        [s completePuzzleWin:YES];
                    } else {
                        s.statusLabel.text = CKL(@"Best move! Keep going...");
                        s.boardView.interactive = YES;
                    }
                }
            });
        }
    } else {
        if (!_puzzleFailed) {
            _puzzleFailed = YES;
            [self recordSubmissionWin:NO];
        }
        [boardView reloadPositionAnimated:YES];
        _statusLabel.text = CKL(@"Incorrect — Try again or tap Hint");
        [[CKSoundManager sharedManager] playSound:CKSoundCheck];
    }
}

- (void)completePuzzleWin:(BOOL)win {
    _puzzleSolved = YES;
    _boardView.interactive = NO;
    _statusLabel.text = _puzzleFailed ? CKL(@"Solved (with mistake)") : CKL(@"Solved!");
    [[CKSoundManager sharedManager] playSound:CKSoundGameOver];

    NSString *pid = _currentPuzzle[@"puzzle"][@"id"];
    [[CKDatabase sharedDatabase] markPuzzleSolved:pid];
    if (!_puzzleFailed) {
        [self recordSubmissionWin:YES];
    }
}

- (void)recordSubmissionWin:(BOOL)win {
    NSString *pid = _currentPuzzle[@"puzzle"][@"id"];
    if (!pid) return;
    [[CKDatabase sharedDatabase] enqueuePuzzleSubmission:pid angle:_currentAngle win:win rated:YES];
    [self flushPendingSubmissions];
}

- (void)retryTapped {
    if (_currentPuzzle) {
        [self startPuzzlePayload:_currentPuzzle];
    }
}

- (void)hintTapped {
    if (_puzzleSolved || (_solutionIndex % 2) != 0 || _solutionIndex >= (NSInteger)_solutionMoves.count) return;
    NSString *uci = _solutionMoves[_solutionIndex];
    if (uci.length >= 2) {
        NSInteger fromSq = [CKChessPosition squareFromName:[uci substringToIndex:2]];
        if (fromSq >= 0) {
            [_boardView setAnnotations:@[[CKBoardAnnotation circleAt:fromSq color:CKAnnotationAmber]]];
        }
    }
}

- (void)pickThemeTapped {
    NSArray *angles = @[@"mix", @"fork", @"pin", @"skewer", @"mateIn1", @"mateIn2", @"discoveredAttack", @"sacrifice", @"endgame"];
    NSMutableArray *titles = [NSMutableArray arrayWithCapacity:angles.count];
    for (NSString *a in angles) {
        [titles addObject:[CKThemeManager displayNameForPuzzleTheme:a]];
    }
    [CKAlert showActionSheetWithTitle:CKL(@"Select Puzzle Theme")
                               inView:self.view
                          cancelTitle:CKL(@"Cancel")
                     destructiveTitle:nil
                          otherTitles:titles
                           completion:^(NSInteger buttonIndex, BOOL isCancel, BOOL isDestructive) {
        if (!isCancel && buttonIndex >= 0 && buttonIndex < (NSInteger)angles.count) {
            self.currentAngle = angles[buttonIndex];
            [self.puzzleQueue removeAllObjects];
            [self loadNextPuzzle];
        }
    }];
}

#pragma mark - Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isLandscape = (sz.width > sz.height);
    CGFloat navH = 0.0;

    if (isLandscape) {
        CGFloat margin = 12.0;
        CGFloat boardSz = sz.height - navH - margin * 2;
        _boardView.frame = CGRectMake(margin, navH + margin, boardSz, boardSz);
        CGFloat rx = boardSz + margin * 2;
        CGFloat rw = sz.width - rx - margin;
        _infoPanel.frame = CGRectMake(rx, navH + margin, rw, 90);
        _controlsBar.frame = CGRectMake(rx, navH + margin + 102, rw, 40);
    } else {
        CGFloat boardSz = MIN(sz.width, sz.height - navH - 144);
        CGFloat bx = (sz.width - boardSz) * 0.5;
        _boardView.frame = CGRectMake(bx, navH + 4, boardSz, boardSz);
        _infoPanel.frame = CGRectMake(8, navH + boardSz + 10, sz.width - 16, 72);
        _controlsBar.frame = CGRectMake(8, navH + boardSz + 88, sz.width - 16, 38);
    }

    _statusLabel.frame = CGRectMake(12, 8, _infoPanel.bounds.size.width - 24, 22);
    _metaLabel.frame = CGRectMake(12, 32, _infoPanel.bounds.size.width - 24, 34);

    CGFloat cw = _controlsBar.bounds.size.width;
    CGFloat ch = _controlsBar.bounds.size.height;
    CGFloat gap = 6.0;
    CGFloat bw = (cw - gap * 4.0) / 5.0;
    _dailyBtn.frame = CGRectMake(0, 0, bw, ch);
    _themeBtn.frame = CGRectMake(bw + gap, 0, bw, ch);
    _retryBtn.frame = CGRectMake((bw + gap) * 2, 0, bw, ch);
    _hintBtn.frame = CGRectMake((bw + gap) * 3, 0, bw, ch);
    _nextBtn.frame = CGRectMake((bw + gap) * 4, 0, bw, ch);
}

@end
