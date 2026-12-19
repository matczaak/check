#import "CKLearnLessonVC.h"
#import "CKBoardView.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKSoundManager.h"
#import "CKRootContainerVC.h"

@interface CKLearnLessonVC () <CKBoardViewDelegate>
@property (nonatomic, strong) CKLearnLesson *lesson;
@property (nonatomic, strong) CKLearnOpening *opening;

// Lesson state
@property (nonatomic, assign) NSInteger stageIndex;
@property (nonatomic, assign) NSInteger moveStepIndex;
@property (nonatomic, assign) NSInteger stageMistakes;
@property (nonatomic, assign) NSInteger totalMistakes;
@property (nonatomic, assign) NSInteger hintLevel; // 0 = none, 1 = text, 2 = board arrow
@property (nonatomic, assign) BOOL stageSolved;
@property (nonatomic, assign) BOOL lessonCompleted;
@property (nonatomic, assign) BOOL waitingForAutoReply;

// Opening state
@property (nonatomic, assign) NSInteger openingMoveIndex; // 0..uciMoves.count
@property (nonatomic, strong) NSTimer *autoPlayTimer;

// UI
@property (nonatomic, strong) CKBoardView *boardView;
@property (nonatomic, strong) CKLeatherPanel *coachPanel;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *starsLabel;
@property (nonatomic, strong) CKRecessedWellView *messageWell;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UILabel *statusBannerLabel;

// Controls
@property (nonatomic, strong) CKBrassButton *primaryBtn;   // Continue / Next / Play
@property (nonatomic, strong) CKBrassButton *secondaryBtn; // Hint / Prev
@property (nonatomic, strong) CKBrassButton *tertiaryBtn;  // Retry / Analyze
@end

@implementation CKLearnLessonVC

- (instancetype)initWithLesson:(CKLearnLesson *)lesson {
    self = [super init];
    if (self) {
        _lesson = lesson;
        self.title = lesson.title ?: CKL(@"Lesson");
    }
    return self;
}

- (instancetype)initWithOpening:(CKLearnOpening *)opening {
    self = [super init];
    if (self) {
        _opening = opening;
        self.title = opening.name ?: CKL(@"Opening");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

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

    _starsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _starsLabel.backgroundColor = [UIColor clearColor];
    _starsLabel.textAlignment = NSTextAlignmentRight;
    _starsLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:14.0] ?: [UIFont boldSystemFontOfSize:14.0];
    [_coachPanel addSubview:_starsLabel];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.backgroundColor = [UIColor clearColor];
    _titleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:17.0] ?: [UIFont boldSystemFontOfSize:17.0];
    _titleLabel.numberOfLines = 2;
    _titleLabel.adjustsFontSizeToFitWidth = YES;
    _titleLabel.minimumScaleFactor = 0.78;
    [_coachPanel addSubview:_titleLabel];

    _messageWell = [[CKRecessedWellView alloc] initWithFrame:CGRectZero];
    [_coachPanel addSubview:_messageWell];

    _messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _messageLabel.backgroundColor = [UIColor clearColor];
    _messageLabel.font = [UIFont fontWithName:@"HelveticaNeue" size:14.0] ?: [UIFont systemFontOfSize:14.0];
    _messageLabel.numberOfLines = 0;
    [_messageWell addSubview:_messageLabel];

    _statusBannerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _statusBannerLabel.backgroundColor = [UIColor clearColor];
    _statusBannerLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0] ?: [UIFont boldSystemFontOfSize:13.0];
    _statusBannerLabel.textAlignment = NSTextAlignmentCenter;
    _statusBannerLabel.numberOfLines = 2;
    [_coachPanel addSubview:_statusBannerLabel];

    _primaryBtn = [CKBrassButton buttonWithTitle:@"" style:CKButtonStyleBrass];
    [_primaryBtn addTarget:self action:@selector(primaryTapped) forControlEvents:UIControlEventTouchUpInside];
    [_coachPanel addSubview:_primaryBtn];

    _secondaryBtn = [CKBrassButton buttonWithTitle:@"" style:CKButtonStyleWalnut];
    [_secondaryBtn addTarget:self action:@selector(secondaryTapped) forControlEvents:UIControlEventTouchUpInside];
    [_coachPanel addSubview:_secondaryBtn];

    _tertiaryBtn = [CKBrassButton buttonWithTitle:@"" style:CKButtonStyleWalnut];
    [_tertiaryBtn addTarget:self action:@selector(tertiaryTapped) forControlEvents:UIControlEventTouchUpInside];
    [_coachPanel addSubview:_tertiaryBtn];

    [self applyTheme];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];

    if (_lesson) {
        [self loadStageAtIndex:0];
    } else if (_opening) {
        [self loadOpeningAtIndex:0 animated:NO];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = YES;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopAutoPlay];
    [UIApplication sharedApplication].idleTimerDisabled = NO;
}

- (void)dealloc {
    [_autoPlayTimer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    self.view.backgroundColor = [UIColor clearColor];
    _badgeLabel.textColor = [tm accentColor];
    _starsLabel.textColor = [tm accentColor];
    _titleLabel.textColor = [tm primaryTextColor];
    _titleLabel.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    _titleLabel.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    _messageLabel.textColor = [tm primaryTextColor];
    _statusBannerLabel.textColor = [tm accentColor];
}

#pragma mark - Interactive Lesson Mode

- (CKLearnStage *)currentStage {
    if (!_lesson || _stageIndex < 0 || _stageIndex >= (NSInteger)_lesson.stages.count) return nil;
    return _lesson.stages[_stageIndex];
}

- (void)loadStageAtIndex:(NSInteger)idx {
    if (!_lesson || idx < 0 || idx >= (NSInteger)_lesson.stages.count) return;
    _stageIndex = idx;
    _moveStepIndex = 0;
    _stageMistakes = 0;
    _hintLevel = 0;
    _stageSolved = NO;
    _lessonCompleted = NO;
    _waitingForAutoReply = NO;

    CKLearnStage *st = [self currentStage];
    CKChessPosition *pos = [[CKChessPosition alloc] initWithFEN:st.fen chess960:NO];
    BOOL needsUnderpromo = NO;
    for (NSString *uci in st.solutionUCI) {
        if (uci.length == 5 && ![uci hasSuffix:@"q"]) {
            needsUnderpromo = YES;
            break;
        }
    }
    _boardView.forcePromotionPicker = needsUnderpromo;
    _boardView.flipped = st.flipped;
    _boardView.interactive = YES;
    _boardView.allowedColor = pos.sideToMove;
    [_boardView setLastMoveFrom:-1 to:-1];
    [_boardView setPosition:pos animated:NO];

    [self applyGuideAnnotationsForStage:st includeSolutionArrow:NO];

    _badgeLabel.text = [NSString stringWithFormat:CKL(@"%@  •  Stage %ld / %ld"),
                        _lesson.chapter.uppercaseString, (long)(idx + 1), (long)_lesson.stages.count];
    _titleLabel.text = _lesson.title;
    _messageLabel.text = st.prompt;
    _statusBannerLabel.text = (pos.sideToMove == 0) ? CKL(@"White to move") : CKL(@"Black to move");
    _statusBannerLabel.textColor = [[CKThemeManager sharedManager] secondaryTextColor];

    [self updateStarsDisplay:[CKLearnCatalog starsForLessonId:_lesson.lessonId]];

    _primaryBtn.enabled = NO;
    _primaryBtn.alpha = 0.55;
    [_primaryBtn setTitle:(idx + 1 < (NSInteger)_lesson.stages.count) ? CKL(@"Next Stage →") : CKL(@"Finish Lesson") forState:UIControlStateNormal];
    [_secondaryBtn setTitle:CKL(@"Hint") forState:UIControlStateNormal];
    [_tertiaryBtn setTitle:CKL(@"Retry") forState:UIControlStateNormal];
    [self.view setNeedsLayout];
}

- (void)applyGuideAnnotationsForStage:(CKLearnStage *)st includeSolutionArrow:(BOOL)showSolArrow {
    NSMutableArray *anns = [NSMutableArray array];
    for (NSString *sqAlg in st.highlightSquares) {
        NSInteger sq = [CKLearnCatalog squareIndexFromAlgebraic:sqAlg];
        if (sq >= 0) [anns addObject:[CKBoardAnnotation circleAt:sq color:CKAnnotationGreen]];
    }
    for (NSArray *pair in st.guideArrows) {
        if (pair.count >= 2) {
            NSInteger f = [CKLearnCatalog squareIndexFromAlgebraic:pair[0]];
            NSInteger t = [CKLearnCatalog squareIndexFromAlgebraic:pair[1]];
            if (f >= 0 && t >= 0) [anns addObject:[CKBoardAnnotation arrowFrom:f to:t color:CKAnnotationBlue]];
        }
    }
    if (showSolArrow && _moveStepIndex < (NSInteger)st.solutionUCI.count) {
        NSString *uci = st.solutionUCI[_moveStepIndex];
        if (uci.length >= 4 && ![uci hasPrefix:@"#"]) {
            NSInteger f = [CKLearnCatalog squareIndexFromAlgebraic:[uci substringWithRange:NSMakeRange(0, 2)]];
            NSInteger t = [CKLearnCatalog squareIndexFromAlgebraic:[uci substringWithRange:NSMakeRange(2, 2)]];
            if (f >= 0 && t >= 0) {
                [anns addObject:[CKBoardAnnotation arrowFrom:f to:t color:CKAnnotationAmber]];
            }
        }
    }
    [_boardView setAnnotations:anns];
}

- (void)updateStarsDisplay:(NSInteger)stars {
    NSMutableString *s = [NSMutableString string];
    for (NSInteger i = 0; i < 3; ++i) {
        [s appendString:(i < stars) ? @"★" : @"☆"];
    }
    _starsLabel.text = s;
}

- (void)boardView:(CKBoardView *)boardView didAttemptMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar {
    if (!_lesson || _stageSolved || _waitingForAutoReply) {
        [_boardView reloadPositionAnimated:YES];
        return;
    }

    CKLearnStage *st = [self currentStage];
    CKChessPosition *pos = _boardView.position;
    NSString *uci = [pos resolveLegalUCIMoveFrom:fromSq to:toSq promotion:promoChar];
    if (!uci) {
        [_boardView reloadPositionAnimated:YES];
        return;
    }

    NSString *expected = (_moveStepIndex < (NSInteger)st.solutionUCI.count) ? st.solutionUCI[_moveStepIndex] : nil;
    BOOL correct = NO;
    if ([expected isEqualToString:@"#mate"]) {
        CKChessPosition *copy = [[CKChessPosition alloc] initWithFEN:[pos fen] chess960:NO];
        [copy makeUCIMove:uci];
        correct = [copy isCheckmate];
    } else if (expected.length >= 4) {
        // Accept exact UCI match (or match without promotion suffix if auto-queen matches)
        correct = [uci isEqualToString:expected] ||
                  (expected.length == 4 && uci.length == 5 && [uci hasPrefix:expected]);
    }

    if (!correct) {
        _stageMistakes++;
        _totalMistakes++;
        [_boardView reloadPositionAnimated:YES];
        _statusBannerLabel.text = CKL(@"Not quite — try another move or tap Hint.");
        _statusBannerLabel.textColor = [UIColor colorWithRed:0.86 green:0.32 blue:0.26 alpha:1.0];
        return;
    }

    // Play the player's correct move!
    BOOL isCap = ([pos pieceColorAtSquare:toSq] >= 0);
    [pos makeUCIMove:uci];
    [_boardView setLastMoveFrom:fromSq to:toSq];
    [_boardView clearAnnotations];
    [_boardView reloadPositionAnimated:YES];

    if ([pos isCheckmate] || [pos isInCheck]) {
        [[CKSoundManager sharedManager] playSound:CKSoundCheck];
    } else {
        [[CKSoundManager sharedManager] playSound:isCap ? CKSoundCapture : CKSoundMove];
    }

    _moveStepIndex++;

    // Check if there's an automatic opponent reply next in the sequence
    if (_moveStepIndex < (NSInteger)st.solutionUCI.count) {
        NSString *replyUCI = st.solutionUCI[_moveStepIndex];
        _waitingForAutoReply = YES;
        _boardView.interactive = NO;
        _statusBannerLabel.text = CKL(@"Good move! Continue the sequence...");
        _statusBannerLabel.textColor = [[CKThemeManager sharedManager] accentColor];

        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.38 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            NSInteger rf = [CKLearnCatalog squareIndexFromAlgebraic:[replyUCI substringWithRange:NSMakeRange(0, 2)]];
            NSInteger rt = [CKLearnCatalog squareIndexFromAlgebraic:[replyUCI substringWithRange:NSMakeRange(2, 2)]];
            BOOL rCap = ([s.boardView.position pieceColorAtSquare:rt] >= 0);
            [s.boardView.position makeUCIMove:replyUCI];
            [s.boardView setLastMoveFrom:rf to:rt];
            [s.boardView reloadPositionAnimated:YES];
            [[CKSoundManager sharedManager] playSound:rCap ? CKSoundCapture : CKSoundMove];
            s.moveStepIndex++;
            s.waitingForAutoReply = NO;
            s.boardView.interactive = YES;
            s.boardView.allowedColor = s.boardView.position.sideToMove;
            s.statusBannerLabel.text = CKL(@"Your turn — finish the tactic!");
        });
        return;
    }

    // Stage completed!
    _stageSolved = YES;
    _boardView.interactive = NO;
    _messageLabel.text = st.explanation;
    _primaryBtn.enabled = YES;
    _primaryBtn.alpha = 1.0;

    if (_stageIndex + 1 >= (NSInteger)_lesson.stages.count) {
        _lessonCompleted = YES;
        NSInteger stars = (_totalMistakes == 0) ? 3 : (_totalMistakes <= 2 ? 2 : 1);
        [CKLearnCatalog saveStars:stars forLessonId:_lesson.lessonId];
        [self updateStarsDisplay:stars];
        _statusBannerLabel.text = [NSString stringWithFormat:CKL(@"Lesson Mastered!  %@  (%ld/3 stars)"),
                                   _starsLabel.text, (long)stars];
        _statusBannerLabel.textColor = [UIColor colorWithRed:0.32 green:0.74 blue:0.46 alpha:1.0];
        CKLearnLesson *nextL = [CKLearnCatalog lessonAfterLesson:_lesson];
        [_primaryBtn setTitle:nextL ? CKL(@"Next Lesson →") : CKL(@"Back to Academy") forState:UIControlStateNormal];
        [[CKSoundManager sharedManager] playSound:CKSoundGameOver];
    } else {
        _statusBannerLabel.text = CKL(@"Excellent! Tap Next Stage to continue.");
        _statusBannerLabel.textColor = [UIColor colorWithRed:0.32 green:0.74 blue:0.46 alpha:1.0];
    }
    [self.view setNeedsLayout];
}

#pragma mark - Opening Explorer Mode

- (void)loadOpeningAtIndex:(NSInteger)moveIdx animated:(BOOL)animated {
    if (!_opening) return;
    NSInteger clamped = MAX(0, MIN((NSInteger)_opening.uciMoves.count, moveIdx));
    _openingMoveIndex = clamped;

    CKChessPosition *pos = [[CKChessPosition alloc] init];
    NSInteger lastFrom = -1, lastTo = -1;
    for (NSInteger i = 0; i < clamped; ++i) {
        NSString *uci = _opening.uciMoves[i];
        if (uci.length >= 4) {
            lastFrom = [CKLearnCatalog squareIndexFromAlgebraic:[uci substringWithRange:NSMakeRange(0, 2)]];
            lastTo = [CKLearnCatalog squareIndexFromAlgebraic:[uci substringWithRange:NSMakeRange(2, 2)]];
        }
        [pos makeUCIMove:uci];
    }

    _boardView.flipped = _opening.flipped;
    _boardView.interactive = NO;
    [_boardView setLastMoveFrom:lastFrom to:lastTo];
    [_boardView setPosition:pos animated:animated];

    if (clamped < (NSInteger)_opening.uciMoves.count) {
        NSString *nextUCI = _opening.uciMoves[clamped];
        NSInteger nf = [CKLearnCatalog squareIndexFromAlgebraic:[nextUCI substringWithRange:NSMakeRange(0, 2)]];
        NSInteger nt = [CKLearnCatalog squareIndexFromAlgebraic:[nextUCI substringWithRange:NSMakeRange(2, 2)]];
        if (nf >= 0 && nt >= 0) {
            [_boardView setAnnotations:@[[CKBoardAnnotation arrowFrom:nf to:nt color:CKAnnotationGreen]]];
        }
    } else {
        [_boardView clearAnnotations];
    }

    _badgeLabel.text = [NSString stringWithFormat:CKL(@"OPENING GUIDE  •  %@  •  Move %ld / %ld"),
                        _opening.eco, (long)clamped, (long)_opening.uciMoves.count];
    _starsLabel.text = _opening.eco;
    _titleLabel.text = _opening.name;
    if (clamped == 0) {
        _messageLabel.text = [NSString stringWithFormat:CKL(@"%@\n\nTap Next Move to step through the opening with coaching commentary on each move."), _opening.subtitle];
        _statusBannerLabel.text = CKL(@"Starting Position");
    } else if (clamped - 1 < (NSInteger)_opening.moveNotes.count) {
        _messageLabel.text = _opening.moveNotes[clamped - 1];
        _statusBannerLabel.text = (clamped == (NSInteger)_opening.uciMoves.count)
            ? CKL(@"Main line complete — try it in Analysis!")
            : CKL(@"Green arrow previews the next book move");
    }
    _statusBannerLabel.textColor = [[CKThemeManager sharedManager] accentColor];

    _primaryBtn.enabled = YES;
    _primaryBtn.alpha = 1.0;
    [_primaryBtn setTitle:(clamped < (NSInteger)_opening.uciMoves.count) ? CKL(@"Next Move →") : CKL(@"Restart Line") forState:UIControlStateNormal];
    [_secondaryBtn setTitle:CKL(@"← Previous") forState:UIControlStateNormal];
    [_tertiaryBtn setTitle:CKL(@"Open in Analysis") forState:UIControlStateNormal];
    [self.view setNeedsLayout];
}

- (void)stopAutoPlay {
    [_autoPlayTimer invalidate];
    _autoPlayTimer = nil;
}

#pragma mark - Button Actions

- (void)primaryTapped {
    if (_lesson) {
        if (!_stageSolved) return;
        if (_lessonCompleted) {
            CKLearnLesson *nextL = [CKLearnCatalog lessonAfterLesson:_lesson];
            if (nextL) {
                _lesson = nextL;
                _totalMistakes = 0;
                self.title = nextL.title;
                [self loadStageAtIndex:0];
            } else {
                [self.navigationController popViewControllerAnimated:YES];
            }
        } else {
            [self loadStageAtIndex:_stageIndex + 1];
        }
    } else if (_opening) {
        if (_openingMoveIndex < (NSInteger)_opening.uciMoves.count) {
            [self loadOpeningAtIndex:_openingMoveIndex + 1 animated:YES];
            [[CKSoundManager sharedManager] playSound:CKSoundMove];
        } else {
            [self loadOpeningAtIndex:0 animated:NO];
        }
    }
}

- (void)secondaryTapped {
    if (_lesson) {
        if (_stageSolved) return;
        CKLearnStage *st = [self currentStage];
        _hintLevel++;
        if (_hintLevel == 1) {
            _statusBannerLabel.text = CKL(@"Coach Hint");
            _statusBannerLabel.textColor = [[CKThemeManager sharedManager] accentColor];
            _messageLabel.text = [NSString stringWithFormat:@"%@\n\nHint: %@", st.prompt, st.hint];
            [_secondaryBtn setTitle:CKL(@"Show Arrow") forState:UIControlStateNormal];
            [self.view setNeedsLayout];
        } else {
            _totalMistakes++;
            [self applyGuideAnnotationsForStage:st includeSolutionArrow:YES];
            _statusBannerLabel.text = CKL(@"Follow the amber arrow on the board!");
            _statusBannerLabel.textColor = [[CKThemeManager sharedManager] accentColor];
        }
    } else if (_opening) {
        if (_openingMoveIndex > 0) {
            [self loadOpeningAtIndex:_openingMoveIndex - 1 animated:YES];
        }
    }
}

- (void)tertiaryTapped {
    if (_lesson) {
        [self loadStageAtIndex:_stageIndex];
    } else if (_opening) {
        // Build clean SAN/PGN from opening UCI moves and launch Analysis Studio
        CKChessPosition *pos = [[CKChessPosition alloc] init];
        NSMutableString *pgn = [NSMutableString string];
        for (NSInteger i = 0; i < (NSInteger)_opening.uciMoves.count; ++i) {
            NSString *uci = _opening.uciMoves[i];
            NSString *san = [pos sanForUCIMove:uci] ?: uci;
            if (i % 2 == 0) [pgn appendFormat:@"%ld. %@ ", (long)(i / 2 + 1), san];
            else [pgn appendFormat:@"%@ ", san];
            [pos makeUCIMove:uci];
        }
        [[CKRootContainerVC sharedRoot] presentAnalysisWithPGN:pgn];
    }
}

#pragma mark - Layout

- (CGFloat)idealMessageWellHeightForWidth:(CGFloat)panelWidth maxHeight:(CGFloat)maxH {
    CGFloat textW = MAX(60.0, panelWidth - 44.0);
    CGFloat minH = 52.0; // Cleanly fits 2 lines for safety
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
    _starsLabel.frame = CGRectMake(s.width - m - 66, 8, 66, 18);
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
