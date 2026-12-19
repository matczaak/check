#import "CKPracticeVC.h"
#import "CKBoardView.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKSoundManager.h"
#import "CKLocalStockfish.h"
#import "CKChessBridge.h"

@interface CKPracticeVC () <CKBoardViewDelegate>
@property (nonatomic, strong) CKPracticeStudy *study;
@property (nonatomic, assign) NSInteger chapterIndex;
@property (nonatomic, assign) NSInteger playerColor;
@property (nonatomic, assign) NSInteger playerMovesMade;
@property (nonatomic, assign) BOOL chapterSolved;
@property (nonatomic, assign) BOOL waitingForEngine;
@property (nonatomic, assign) NSUInteger evalGeneration;

// Baseline engine knowledge for current turn
@property (nonatomic, assign) BOOL hasBaseline;
@property (nonatomic, assign) BOOL baselineIsMate;
@property (nonatomic, assign) NSInteger baselineMateIn;
@property (nonatomic, assign) NSInteger baselineCP;
@property (nonatomic, copy) NSString *hintMoveUCI;

// UI (same sleek compact layout as CKLearnLessonVC)
@property (nonatomic, strong) CKBoardView *boardView;
@property (nonatomic, strong) CKLeatherPanel *coachPanel;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *counterLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) CKRecessedWellView *messageWell;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UILabel *statusBannerLabel;

@property (nonatomic, strong) CKBrassButton *primaryBtn;   // Next Chapter
@property (nonatomic, strong) CKBrassButton *secondaryBtn; // Hint
@property (nonatomic, strong) CKBrassButton *tertiaryBtn;  // Retry
@end

@implementation CKPracticeVC

- (instancetype)initWithStudy:(CKPracticeStudy *)study startIndex:(NSInteger)startIndex {
    self = [super init];
    if (self) {
        _study = study;
        _chapterIndex = MAX(0, MIN((NSInteger)study.chapters.count - 1, startIndex));
        self.title = study.title ?: CKL(@"Practice");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    // Quick Prev / Next chapter bar buttons so user can jump across chapters easily
    UIBarButtonItem *prevItem = [[UIBarButtonItem alloc] initWithTitle:@"‹ Prev"
                                                                 style:UIBarButtonItemStylePlain
                                                                target:self
                                                                action:@selector(prevChapterTapped)];
    UIBarButtonItem *nextItem = [[UIBarButtonItem alloc] initWithTitle:@"Next ›"
                                                                 style:UIBarButtonItemStylePlain
                                                                target:self
                                                                action:@selector(nextChapterTapped)];
    self.navigationItem.rightBarButtonItems = @[nextItem, prevItem];

    _boardView = [[CKBoardView alloc] initWithFrame:CGRectZero];
    _boardView.delegate = self;
    _boardView.allowPremoves = NO;
    [self.view addSubview:_boardView];

    _coachPanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_coachPanel];

    _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _badgeLabel.backgroundColor = [UIColor clearColor];
    _badgeLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:11.0] ?: [UIFont boldSystemFontOfSize:11.0];
    [_coachPanel addSubview:_badgeLabel];

    _counterLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _counterLabel.backgroundColor = [UIColor clearColor];
    _counterLabel.textAlignment = NSTextAlignmentRight;
    _counterLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:12.0] ?: [UIFont boldSystemFontOfSize:12.0];
    [_coachPanel addSubview:_counterLabel];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.backgroundColor = [UIColor clearColor];
    _titleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:16.5] ?: [UIFont boldSystemFontOfSize:16.5];
    _titleLabel.numberOfLines = 1;
    _titleLabel.adjustsFontSizeToFitWidth = YES;
    _titleLabel.minimumScaleFactor = 0.75;
    [_coachPanel addSubview:_titleLabel];

    _messageWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_coachPanel addSubview:_messageWell];

    _messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _messageLabel.backgroundColor = [UIColor clearColor];
    _messageLabel.font = [UIFont fontWithName:@"HelveticaNeue" size:13.5] ?: [UIFont systemFontOfSize:13.5];
    _messageLabel.numberOfLines = 0;
    [_messageWell addSubview:_messageLabel];

    _statusBannerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _statusBannerLabel.backgroundColor = [UIColor clearColor];
    _statusBannerLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0] ?: [UIFont boldSystemFontOfSize:13.0];
    _statusBannerLabel.textAlignment = NSTextAlignmentCenter;
    _statusBannerLabel.numberOfLines = 2;
    [_coachPanel addSubview:_statusBannerLabel];

    _primaryBtn = [CKBrassButton buttonWithTitle:CKL(@"Next Exercise →") style:CKButtonStyleBrass];
    [_primaryBtn addTarget:self action:@selector(primaryTapped) forControlEvents:UIControlEventTouchUpInside];
    [_coachPanel addSubview:_primaryBtn];

    _secondaryBtn = [CKBrassButton buttonWithTitle:CKL(@"Hint") style:CKButtonStyleWalnut];
    [_secondaryBtn addTarget:self action:@selector(hintTapped) forControlEvents:UIControlEventTouchUpInside];
    [_coachPanel addSubview:_secondaryBtn];

    _tertiaryBtn = [CKBrassButton buttonWithTitle:CKL(@"Retry") style:CKButtonStyleWalnut];
    [_tertiaryBtn addTarget:self action:@selector(retryTapped) forControlEvents:UIControlEventTouchUpInside];
    [_coachPanel addSubview:_tertiaryBtn];

    [self applyTheme];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];

    [self loadChapterAtIndex:_chapterIndex];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = YES;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = NO;
    _evalGeneration++;
    [[CKLocalStockfish sharedEngine] stopSearch];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    self.view.backgroundColor = [UIColor clearColor];
    _badgeLabel.textColor = [tm accentColor];
    _counterLabel.textColor = [tm accentColor];
    _titleLabel.textColor = [tm primaryTextColor];
    _titleLabel.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    _titleLabel.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    _messageLabel.textColor = [tm primaryTextColor];
    _statusBannerLabel.textColor = [tm accentColor];
}

- (CKPracticeChapter *)currentChapter {
    if (!_study || _chapterIndex < 0 || _chapterIndex >= (NSInteger)_study.chapters.count) return nil;
    return _study.chapters[_chapterIndex];
}

- (void)loadChapterAtIndex:(NSInteger)idx {
    if (!_study || idx < 0 || idx >= (NSInteger)_study.chapters.count) return;
    _chapterIndex = idx;
    _playerMovesMade = 0;
    _chapterSolved = NO;
    _waitingForEngine = NO;
    _hasBaseline = NO;
    _hintMoveUCI = nil;
    _evalGeneration++;
    [[CKLocalStockfish sharedEngine] stopSearch];

    CKPracticeChapter *ch = [self currentChapter];
    CKChessPosition *pos = [[CKChessPosition alloc] initWithFEN:ch.fen chess960:NO];
    _playerColor = pos.sideToMove;

    _boardView.flipped = ch.flipped;
    _boardView.interactive = YES;
    _boardView.allowedColor = _playerColor;
    // Allow choosing Knight/Rook/Bishop freely in underpromotion & endgame studies
    _boardView.forcePromotionPicker = ([_study.studyId isEqualToString:@"49fDW0wP"] || [ch.goalType isEqualToString:@"promotion"]);
    [_boardView setLastMoveFrom:-1 to:-1];
    [_boardView setPosition:pos animated:NO];
    [self applyGuideAnnotationsForChapter:ch hintUCI:nil];

    BOOL alreadyDone = [CKLearnCatalog isPracticeChapterDone:_study.studyId index:idx];
    _badgeLabel.text = [NSString stringWithFormat:@"%@  •  %ld / %ld%@",
                        _study.section.uppercaseString, (long)(idx + 1), (long)_study.chapters.count,
                        alreadyDone ? @"  ✓" : @""];
    _counterLabel.text = [NSString stringWithFormat:@"%ld / %ld",
                          (long)[CKLearnCatalog completedCountForPracticeStudy:_study],
                          (long)_study.chapters.count];
    _titleLabel.text = ch.title;

    NSString *goalStr = [ch goalDescription];
    _messageLabel.text = (ch.comment.length > 0)
        ? [NSString stringWithFormat:@"%@  %@", goalStr, ch.comment]
        : goalStr;

    _statusBannerLabel.text = (_playerColor == 0) ? CKL(@"White to move — play against Stockfish") : CKL(@"Black to move — play against Stockfish");
    _statusBannerLabel.textColor = [[CKThemeManager sharedManager] secondaryTextColor];

    _primaryBtn.enabled = alreadyDone;
    _primaryBtn.alpha = alreadyDone ? 1.0 : 0.55;
    [_primaryBtn setTitle:(idx + 1 < (NSInteger)_study.chapters.count) ? CKL(@"Next Exercise →") : CKL(@"Finish Study") forState:UIControlStateNormal];

    [self.view setNeedsLayout];
    [self preEvaluateCurrentPosition];
}

- (void)applyGuideAnnotationsForChapter:(CKPracticeChapter *)ch hintUCI:(NSString *)hintUCI {
    NSMutableArray *anns = [NSMutableArray array];
    for (NSString *sqAlg in ch.highlightSquares) {
        NSInteger sq = [CKLearnCatalog squareIndexFromAlgebraic:sqAlg];
        if (sq >= 0) [anns addObject:[CKBoardAnnotation circleAt:sq color:CKAnnotationGreen]];
    }
    for (NSArray *pair in ch.guideArrows) {
        if (pair.count >= 2) {
            NSInteger f = [CKLearnCatalog squareIndexFromAlgebraic:pair[0]];
            NSInteger t = [CKLearnCatalog squareIndexFromAlgebraic:pair[1]];
            if (f >= 0 && t >= 0) [anns addObject:[CKBoardAnnotation arrowFrom:f to:t color:CKAnnotationBlue]];
        }
    }
    if (hintUCI.length >= 4) {
        NSInteger f = [CKLearnCatalog squareIndexFromAlgebraic:[hintUCI substringWithRange:NSMakeRange(0, 2)]];
        NSInteger t = [CKLearnCatalog squareIndexFromAlgebraic:[hintUCI substringWithRange:NSMakeRange(2, 2)]];
        if (f >= 0 && t >= 0) {
            [anns addObject:[CKBoardAnnotation arrowFrom:f to:t color:CKAnnotationAmber]];
        }
    }
    [_boardView setAnnotations:anns];
}

- (void)preEvaluateCurrentPosition {
    NSString *fen = [_boardView.position fen];
    NSUInteger gen = ++_evalGeneration;
    __weak typeof(self) weakSelf = self;
    [[CKLocalStockfish sharedEngine] evaluateFEN:fen moves:nil movetimeMs:220 completion:^(CKStockfishInfo *info, NSString *bestMoveUCI) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || s.evalGeneration != gen) return;
        s.hasBaseline = (info != nil);
        s.baselineIsMate = info ? info.isMate : NO;
        s.baselineMateIn = info ? info.mateIn : 0;
        s.baselineCP = info ? info.scoreCP : 0;
        s.hintMoveUCI = bestMoveUCI;
    }];
}

- (void)markChapterSolvedWithMessage:(NSString *)msg {
    _chapterSolved = YES;
    _waitingForEngine = NO;
    _boardView.interactive = NO;
    [CKLearnCatalog markPracticeChapterDone:_study.studyId index:_chapterIndex];

    _counterLabel.text = [NSString stringWithFormat:@"%ld / %ld",
                          (long)[CKLearnCatalog completedCountForPracticeStudy:_study],
                          (long)_study.chapters.count];
    _badgeLabel.text = [NSString stringWithFormat:@"%@  •  %ld / %ld  ✓",
                        _study.section.uppercaseString, (long)(_chapterIndex + 1), (long)_study.chapters.count];
    _statusBannerLabel.text = msg ?: CKL(@"Exercise Completed!");
    _statusBannerLabel.textColor = [UIColor colorWithRed:0.32 green:0.74 blue:0.46 alpha:1.0];
    _primaryBtn.enabled = YES;
    _primaryBtn.alpha = 1.0;
    [[CKSoundManager sharedManager] playSound:CKSoundGameOver];
}

#pragma mark - CKBoardViewDelegate

- (void)boardView:(CKBoardView *)boardView didAttemptMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar {
    if (_chapterSolved || _waitingForEngine) {
        [_boardView reloadPositionAnimated:YES];
        return;
    }

    CKPracticeChapter *ch = [self currentChapter];
    CKChessPosition *pos = _boardView.position;
    NSString *uci = [pos resolveLegalUCIMoveFrom:fromSq to:toSq promotion:promoChar];
    if (!uci) {
        [_boardView reloadPositionAnimated:YES];
        return;
    }

    NSString *beforeFEN = [pos fen];
    BOOL isCap = ([pos pieceColorAtSquare:toSq] >= 0);

    // Apply move optimistically so board feels instant
    [pos makeUCIMove:uci];
    [_boardView setLastMoveFrom:fromSq to:toSq];
    [_boardView clearAnnotations];
    [_boardView reloadPositionAnimated:YES];

    if ([pos isCheckmate] || [pos isInCheck]) {
        [[CKSoundManager sharedManager] playSound:CKSoundCheck];
    } else {
        [[CKSoundManager sharedManager] playSound:isCap ? CKSoundCapture : CKSoundMove];
    }

    // Immediate terminal checks
    if ([pos isCheckmate]) {
        [self markChapterSolvedWithMessage:CKL(@"Checkmate! Exercise mastered!")];
        return;
    }
    if ([pos isStalemate] || [pos isInsufficientMaterial]) {
        if ([ch.goalType isEqualToString:@"drawIn"] || [ch.goalType isEqualToString:@"equalIn"]) {
            [self markChapterSolvedWithMessage:CKL(@"Draw secured! Exercise mastered!")];
        } else {
            // Stalemated when trying to win -> revert!
            CKChessPosition *prev = [[CKChessPosition alloc] initWithFEN:beforeFEN chess960:NO];
            [_boardView setPosition:prev animated:YES];
            _statusBannerLabel.text = CKL(@"Stalemate! Try a move that keeps the win.");
            _statusBannerLabel.textColor = [UIColor colorWithRed:0.86 green:0.32 blue:0.26 alpha:1.0];
        }
        return;
    }

    NSInteger nextMoveCount = _playerMovesMade + 1;
    if ([ch.goalType isEqualToString:@"mateIn"] && ch.goalMoves > 0 && nextMoveCount >= ch.goalMoves) {
        // Used final move without delivering mate
        CKChessPosition *prev = [[CKChessPosition alloc] initWithFEN:beforeFEN chess960:NO];
        [_boardView setPosition:prev animated:YES];
        _statusBannerLabel.text = [NSString stringWithFormat:@"Missed mate in %ld — try another move or tap Hint.", (long)ch.goalMoves];
        _statusBannerLabel.textColor = [UIColor colorWithRed:0.86 green:0.32 blue:0.26 alpha:1.0];
        return;
    }

    // Evaluate resulting position with Stockfish 11
    _waitingForEngine = YES;
    _boardView.interactive = NO;
    _statusBannerLabel.text = CKL(@"Evaluating move...");
    _statusBannerLabel.textColor = [[CKThemeManager sharedManager] secondaryTextColor];

    NSString *afterFEN = [pos fen];
    NSUInteger gen = ++_evalGeneration;
    BOOL wasPromotion = (uci.length == 5);
    __weak typeof(self) weakSelf = self;
    [[CKLocalStockfish sharedEngine] evaluateFEN:afterFEN moves:nil movetimeMs:260 completion:^(CKStockfishInfo *oppInfo, NSString *oppBestMove) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || s.evalGeneration != gen) return;

        // Flip Stockfish's side-to-move (opponent) score to the player's perspective
        BOOL playerMating = (oppInfo && oppInfo.isMate && oppInfo.mateIn < 0);
        NSInteger playerMateIn = playerMating ? (-oppInfo.mateIn) : 0;
        NSInteger playerCP = oppInfo ? (-oppInfo.scoreCP) : 0;

        // Determine if player blundered vs baseline
        BOOL blunder = NO;
        NSString *errMsg = CKL(@"Inaccuracy — try a stronger move or tap Hint.");
        if ([ch.goalType isEqualToString:@"mate"] || [ch.goalType isEqualToString:@"mateIn"]) {
            if (s.hasBaseline && s.baselineIsMate && s.baselineMateIn > 0) {
                if (!playerMating && playerCP < 500) {
                    blunder = YES;
                    errMsg = CKL(@"That lets the king escape — try again or tap Hint!");
                } else if ([ch.goalType isEqualToString:@"mateIn"] && ch.goalMoves > 0) {
                    NSInteger rem = ch.goalMoves - nextMoveCount;
                    if (!playerMating || playerMateIn > rem) {
                        blunder = YES;
                        errMsg = [NSString stringWithFormat:CKL(@"Too slow for mate in %ld — find the forcing line!"), (long)ch.goalMoves];
                    }
                }
            } else if (!playerMating && playerCP < 350 && (!s.hasBaseline || s.baselineCP >= 450)) {
                blunder = YES;
            }
        } else if ([ch.goalType isEqualToString:@"drawIn"] || [ch.goalType isEqualToString:@"equalIn"]) {
            if (playerCP < -160 && (!s.hasBaseline || s.baselineCP > -120)) {
                blunder = YES;
                errMsg = CKL(@"That loses the position — try a better defensive move!");
            }
        } else {
            // evalIn / promotion
            if (s.hasBaseline && s.baselineIsMate && s.baselineMateIn > 0 && !playerMating && playerCP < 450) {
                blunder = YES;
            } else if (s.hasBaseline && !playerMating && (s.baselineCP - playerCP) > 190 && playerCP < MAX(160, ch.goalCP)) {
                blunder = YES;
            }
        }

        if (blunder) {
            CKChessPosition *prev = [[CKChessPosition alloc] initWithFEN:beforeFEN chess960:NO];
            [s.boardView setPosition:prev animated:YES];
            s.waitingForEngine = NO;
            s.boardView.interactive = YES;
            s.statusBannerLabel.text = errMsg;
            s.statusBannerLabel.textColor = [UIColor colorWithRed:0.86 green:0.32 blue:0.26 alpha:1.0];
            return;
        }

        // Good move!
        s.playerMovesMade = nextMoveCount;

        // Check goal completion
        if ([ch.goalType isEqualToString:@"evalIn"]) {
            BOOL hitTarget = playerMating || (playerCP >= ch.goalCP);
            if (hitTarget && (ch.goalMoves <= 1 || s.playerMovesMade >= ch.goalMoves || playerCP >= ch.goalCP + 120)) {
                [s markChapterSolvedWithMessage:CKL(@"Great tactic! Goal achieved!")];
                return;
            }
        } else if ([ch.goalType isEqualToString:@"promotion"]) {
            if (wasPromotion && (playerMating || playerCP >= ch.goalCP - 50)) {
                [s markChapterSolvedWithMessage:CKL(@"Pawn promoted with winning advantage!")];
                return;
            }
        } else if ([ch.goalType isEqualToString:@"drawIn"] || [ch.goalType isEqualToString:@"equalIn"]) {
            if (s.playerMovesMade >= MAX(1, ch.goalMoves) && playerCP >= -110) {
                [s markChapterSolvedWithMessage:CKL(@"Solid defense! Goal achieved!")];
                return;
            }
        }

        // Play Stockfish's best reply!
        if (oppBestMove.length >= 4) {
            NSInteger rf = [CKLearnCatalog squareIndexFromAlgebraic:[oppBestMove substringWithRange:NSMakeRange(0, 2)]];
            NSInteger rt = [CKLearnCatalog squareIndexFromAlgebraic:[oppBestMove substringWithRange:NSMakeRange(2, 2)]];
            BOOL rCap = ([s.boardView.position pieceColorAtSquare:rt] >= 0);
            [s.boardView.position makeUCIMove:oppBestMove];
            [s.boardView setLastMoveFrom:rf to:rt];
            [s.boardView reloadPositionAnimated:YES];
            [[CKSoundManager sharedManager] playSound:([s.boardView.position isInCheck] ? CKSoundCheck : (rCap ? CKSoundCapture : CKSoundMove))];

            // Cache next hint immediately from Stockfish's PV[1] if available!
            s.hasBaseline = YES;
            s.baselineIsMate = playerMating;
            s.baselineMateIn = playerMating ? MAX(1, playerMateIn - 1) : 0;
            s.baselineCP = playerCP;
            s.hintMoveUCI = (oppInfo.pvUCI.count >= 2) ? oppInfo.pvUCI[1] : nil;

            if ([s.boardView.position isStalemate] || [s.boardView.position isInsufficientMaterial]) {
                if ([ch.goalType isEqualToString:@"drawIn"] || [ch.goalType isEqualToString:@"equalIn"]) {
                    [s markChapterSolvedWithMessage:CKL(@"Draw achieved! Exercise mastered!")];
                    return;
                }
            }
        }

        s.waitingForEngine = NO;
        s.boardView.interactive = YES;
        s.boardView.allowedColor = s.playerColor;
        s.statusBannerLabel.text = CKL(@"Good move! Keep going...");
        s.statusBannerLabel.textColor = [[CKThemeManager sharedManager] accentColor];
    }];
}

#pragma mark - Actions

- (void)primaryTapped {
    if (_chapterIndex + 1 < (NSInteger)_study.chapters.count) {
        [self loadChapterAtIndex:_chapterIndex + 1];
    } else {
        [self.navigationController popViewControllerAnimated:YES];
    }
}

- (void)prevChapterTapped {
    if (_chapterIndex > 0) {
        [self loadChapterAtIndex:_chapterIndex - 1];
    }
}

- (void)nextChapterTapped {
    if (_chapterIndex + 1 < (NSInteger)_study.chapters.count) {
        [self loadChapterAtIndex:_chapterIndex + 1];
    }
}

- (void)retryTapped {
    [self loadChapterAtIndex:_chapterIndex];
}

- (void)hintTapped {
    if (_chapterSolved || _waitingForEngine) return;
    CKPracticeChapter *ch = [self currentChapter];
    if (_hintMoveUCI.length >= 4) {
        [self applyGuideAnnotationsForChapter:ch hintUCI:_hintMoveUCI];
        _statusBannerLabel.text = CKL(@"Follow the amber hint arrow!");
        _statusBannerLabel.textColor = [[CKThemeManager sharedManager] accentColor];
        return;
    }

    _statusBannerLabel.text = CKL(@"Computing Stockfish hint...");
    _statusBannerLabel.textColor = [[CKThemeManager sharedManager] secondaryTextColor];
    NSString *fen = [_boardView.position fen];
    NSUInteger gen = ++_evalGeneration;
    __weak typeof(self) weakSelf = self;
    [[CKLocalStockfish sharedEngine] evaluateFEN:fen moves:nil movetimeMs:250 completion:^(CKStockfishInfo *info, NSString *bestMoveUCI) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || s.evalGeneration != gen) return;
        s.hintMoveUCI = bestMoveUCI;
        if (bestMoveUCI.length >= 4) {
            [s applyGuideAnnotationsForChapter:ch hintUCI:bestMoveUCI];
            s.statusBannerLabel.text = CKL(@"Follow the amber hint arrow!");
            s.statusBannerLabel.textColor = [[CKThemeManager sharedManager] accentColor];
        }
    }];
}

#pragma mark - Layout

- (CGFloat)idealMessageWellHeightForWidth:(CGFloat)panelWidth maxHeight:(CGFloat)maxH {
    CGFloat textW = MAX(60.0, panelWidth - 44.0);
    CGFloat minH = 52.0;
    if (_messageLabel.text.length == 0) return minH;
    CGSize sz = [_messageLabel.text sizeWithFont:_messageLabel.font
                               constrainedToSize:CGSizeMake(textW, maxH)
                                   lineBreakMode:NSLineBreakByWordWrapping];
    CGFloat needed = ceil(sz.height) + 16.0;
    return MIN(maxH, MAX(minH, needed));
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
    BOOL isLandscape = (sz.width > sz.height);
    CGFloat pad = isPad ? 14.0 : 10.0;

    if (isLandscape) {
        CGFloat boardSz = MIN(sz.height - pad * 2, sz.width * 0.60);
        CGFloat by = floor((sz.height - boardSz) * 0.5);
        _boardView.frame = CGRectMake(pad, by, boardSz, boardSz);

        CGFloat px = pad * 2 + boardSz;
        CGFloat pw = sz.width - px - pad;
        CGFloat wellH = [self idealMessageWellHeightForWidth:pw maxHeight:124.0];
        BOOL twoRowBtns = (boardSz >= 250.0);
        CGFloat btnBlock = twoRowBtns ? (40.0 + 8.0 + 38.0 + 12.0) : (34.0 + 12.0);
        CGFloat idealH = 56.0 + wellH + 34.0 + btnBlock;
        CGFloat ph = MIN(boardSz, MAX(twoRowBtns ? 240.0 : 184.0, idealH));
        CGFloat py = floor((sz.height - ph) * 0.5);
        _coachPanel.frame = CGRectMake(px, py, pw, ph);
        [self layoutCoachInsideSize:CGSizeMake(pw, ph) wellHeight:wellH twoRowButtons:twoRowBtns];
    } else {
        CGFloat pw = sz.width - pad * 2;
        CGFloat wellH = [self idealMessageWellHeightForWidth:pw maxHeight:isPad ? 108.0 : 88.0];
        BOOL twoRowBtns = isPad;
        CGFloat btnBlock = twoRowBtns ? (40.0 + 8.0 + 38.0 + 12.0) : (36.0 + 10.0);
        CGFloat idealCoachH = 56.0 + wellH + 32.0 + btnBlock;

        CGFloat maxBoardH = sz.height - idealCoachH - pad * 3;
        CGFloat boardSz = floor(MIN(sz.width - pad * 2, MAX(180.0, maxBoardH)));
        CGFloat totalH = boardSz + 10.0 + idealCoachH;
        CGFloat topY = MAX(pad, floor((sz.height - totalH) * 0.5));
        CGFloat bx = floor((sz.width - boardSz) * 0.5);
        _boardView.frame = CGRectMake(bx, topY, boardSz, boardSz);

        CGFloat py = topY + boardSz + 10.0;
        CGFloat ph = MIN(idealCoachH, MAX(156.0, sz.height - py - pad));
        _coachPanel.frame = CGRectMake(pad, py, pw, ph);
        [self layoutCoachInsideSize:CGSizeMake(pw, ph) wellHeight:wellH twoRowButtons:twoRowBtns];
    }
}

- (void)layoutCoachInsideSize:(CGSize)s wellHeight:(CGFloat)desiredWellH twoRowButtons:(BOOL)twoRow {
    CGFloat m = 12.0;
    CGFloat w = s.width - m * 2;
    _badgeLabel.frame = CGRectMake(m, 10, w - 70, 16);
    _counterLabel.frame = CGRectMake(s.width - m - 66, 8, 66, 18);
    _titleLabel.frame = CGRectMake(m, 28, w, 24);

    CGFloat btnH = twoRow ? 38.0 : 34.0;
    CGFloat botY = s.height - m - btnH;
    CGFloat half = floor((w - 8.0) * 0.5);

    if (twoRow) {
        _primaryBtn.frame = CGRectMake(m, botY - 40.0 - 8.0, w, 40.0);
        _secondaryBtn.frame = CGRectMake(m, botY, half, btnH);
        _tertiaryBtn.frame = CGRectMake(m + half + 8.0, botY, w - half - 8.0, btnH);
    } else {
        CGFloat third = floor((w - 16.0) / 3.0);
        _secondaryBtn.frame = CGRectMake(m, botY, third, btnH);
        _tertiaryBtn.frame = CGRectMake(m + third + 8.0, botY, third, btnH);
        _primaryBtn.frame = CGRectMake(m + (third + 8.0) * 2.0, botY, w - (third + 8.0) * 2.0, btnH);
    }

    CGFloat statusH = 22.0;
    CGFloat wellY = 56.0;
    CGFloat maxAvailWell = MAX(46.0, CGRectGetMinY(_primaryBtn.frame) - statusH - wellY - 12.0);
    CGFloat wellH = MIN(desiredWellH, maxAvailWell);
    _messageWell.frame = CGRectMake(m, wellY, w, wellH);
    _messageLabel.frame = CGRectInset(_messageWell.bounds, 10, 6);

    CGFloat statusY = CGRectGetMaxY(_messageWell.frame) + floor((CGRectGetMinY(_primaryBtn.frame) - CGRectGetMaxY(_messageWell.frame) - statusH) * 0.5);
    _statusBannerLabel.frame = CGRectMake(m, statusY, w, statusH);
}

@end
