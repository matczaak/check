#import "CKAnalysisVC.h"
#import "CKBoardView.h"
#import "CKEvalBarView.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKLocalStockfish.h"
#import "CKFairPlayGuard.h"
#import "CKLichessAPI.h"
#import "CKChessBridge.h"
#import "CKSoundManager.h"
#import "CKGameVC.h"
#import "CKRootContainerVC.h"

@interface CKAnalysisVC () <CKBoardViewDelegate, UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) CKEvalBarView *evalBar;
@property (nonatomic, strong) CKBoardView *boardView;
@property (nonatomic, strong) UISegmentedControl *modeSegment; // Engine | Cloud | Masters | Lichess
@property (nonatomic, strong) UIScrollView *moveRibbon;
@property (nonatomic, strong) UILabel *engineInfoLabel;
@property (nonatomic, strong) UILabel *tablebaseBanner;
@property (nonatomic, strong) UITableView *linesTable;
@property (nonatomic, strong) UIView *toolbar;
@property (nonatomic, strong) CKLeatherPanel *fairPlayLockOverlay;
@property (nonatomic, strong) UILabel *fairPlayLockLabel;

@property (nonatomic, strong) CKChessPosition *position;
@property (nonatomic, strong) NSMutableArray *fenHistory;
@property (nonatomic, strong) NSMutableArray *sanHistory;
@property (nonatomic, assign) NSInteger currentPly;
@property (nonatomic, strong) NSMutableArray *pvLines; // NSArray<NSDictionary *>
@property (nonatomic, strong) NSArray *explorerMoves;
@property (nonatomic, assign) BOOL engineRunning;
@end

@implementation CKAnalysisVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Analyze");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Analyze");
    _position = [[CKChessPosition alloc] init];
    _fenHistory = [NSMutableArray arrayWithObject:[_position fen]];
    _sanHistory = [NSMutableArray array];
    _pvLines = [NSMutableArray array];

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:CKL(@"Import")
                                                                              style:UIBarButtonItemStylePlain
                                                                             target:self
                                                                             action:@selector(importTapped)];

    _evalBar = [[CKEvalBarView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_evalBar];

    _boardView = [[CKBoardView alloc] initWithFrame:CGRectZero];
    _boardView.delegate = self;
    _boardView.allowPremoves = NO;
    _boardView.position = _position;
    [self.view addSubview:_boardView];

    _modeSegment = [[UISegmentedControl alloc] initWithItems:@[CKL(@"Stockfish"), CKL(@"Cloud"), CKL(@"Masters"), CKL(@"Lichess")]];
    _modeSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    _modeSegment.selectedSegmentIndex = 0;
    [_modeSegment addTarget:self action:@selector(modeChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:_modeSegment];

    _moveRibbon = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _moveRibbon.showsHorizontalScrollIndicator = NO;
    _moveRibbon.layer.cornerRadius = 4.0;
    [self.view addSubview:_moveRibbon];

    _engineInfoLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _engineInfoLabel.backgroundColor = [UIColor clearColor];
    _engineInfoLabel.font = [UIFont fontWithName:@"Menlo" size:10.5]
        ?: [UIFont fontWithName:@"CourierNewPSMT" size:10.5]
        ?: [UIFont systemFontOfSize:10.5];
    _engineInfoLabel.textAlignment = NSTextAlignmentCenter;
    _engineInfoLabel.text = @"";
    [self.view addSubview:_engineInfoLabel];

    _tablebaseBanner = [[UILabel alloc] initWithFrame:CGRectZero];
    _tablebaseBanner.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
    _tablebaseBanner.font = [UIFont fontWithName:@"Menlo-Bold" size:11.0]
        ?: [UIFont fontWithName:@"CourierNewPS-BoldMT" size:11.0]
        ?: [UIFont boldSystemFontOfSize:11.0];
    _tablebaseBanner.textAlignment = NSTextAlignmentCenter;
    _tablebaseBanner.hidden = YES;
    [self.view addSubview:_tablebaseBanner];

    _linesTable = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _linesTable.dataSource = self;
    _linesTable.delegate = self;
    [self.view addSubview:_linesTable];

    _toolbar = [[UIView alloc] initWithFrame:CGRectZero];
    NSArray *bTitles = @[@"|<", @"<", @">", @">|", CKL(@"Flip"), @"SF"];
    for (NSInteger i = 0; i < (NSInteger)bTitles.count; ++i) {
        CKBrassButton *b = [CKBrassButton buttonWithTitle:bTitles[i] style:(i == 5 ? CKButtonStyleBrass : CKButtonStyleWalnut)];
        b.tag = i;
        b.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:11.5];
        [b addTarget:self action:@selector(toolTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_toolbar addSubview:b];
    }
    [self.view addSubview:_toolbar];

    _fairPlayLockOverlay = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    _fairPlayLockOverlay.hidden = YES;
    _fairPlayLockLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _fairPlayLockLabel.backgroundColor = [UIColor clearColor];
    _fairPlayLockLabel.numberOfLines = 0;
    _fairPlayLockLabel.textAlignment = NSTextAlignmentCenter;
    _fairPlayLockLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:15.0];
    _fairPlayLockLabel.text = CKL(@"Analysis Disabled\n\nEngine, Cloud Eval, Explorer, and Tablebase are locked during live online games to protect your Lichess account.");
    [_fairPlayLockOverlay addSubview:_fairPlayLockLabel];
    [self.view addSubview:_fairPlayLockOverlay];

    [self applyTheme];
    [self updateFairPlayLockState];
    [self refreshAnalysisForCurrentPosition];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:CKThemeDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateFairPlayLockState) name:CKFairPlayLockDidChangeNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (_modeSegment.selectedSegmentIndex == 0 && !_engineRunning) {
        [self refreshAnalysisForCurrentPosition];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [[CKLocalStockfish sharedEngine] stopSearch];
    _engineRunning = NO;
}

- (void)dealloc {
    [[CKLocalStockfish sharedEngine] stopSearch];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [UIColor clearColor];
    _modeSegment.tintColor = [tm accentDarkColor];
    _moveRibbon.backgroundColor = [tm notationPaperColor];
    _engineInfoLabel.textColor = [tm secondaryTextColor];
    _linesTable.backgroundColor = [tm notationPaperColor];
    _tablebaseBanner.textColor = [tm accentColor];
    _fairPlayLockLabel.textColor = [tm accentColor];
    [self refreshMoveRibbon];
    [_linesTable reloadData];
}

- (void)updateFairPlayLockState {
    BOOL locked = [[CKFairPlayGuard sharedGuard] isAnalysisLocked];
    _fairPlayLockOverlay.hidden = !locked;
    if (locked) {
        [[CKLocalStockfish sharedEngine] stopSearch];
        _engineRunning = NO;
        [_pvLines removeAllObjects];
        _explorerMoves = nil;
        [_linesTable reloadData];
    }
}

- (void)loadFEN:(NSString *)fen chess960:(BOOL)chess960 {
    (void)self.view;
    CKChessPosition *testPos = [[CKChessPosition alloc] init];
    if (![testPos setFEN:fen chess960:chess960]) {
        [CKAlert showAlertWithTitle:CKL(@"Invalid FEN")
                            message:CKL(@"The FEN string could not be parsed.")
                        cancelTitle:CKL(@"OK")
                       confirmTitle:nil
                         completion:nil];
        return;
    }
    _position = testPos;
    _fenHistory = [NSMutableArray arrayWithObject:[_position fen]];
    _sanHistory = [NSMutableArray array];
    _currentPly = 0;
    _boardView.position = _position;
    [_boardView setLastMoveFrom:-1 to:-1];
    [self refreshMoveRibbon];
    [self refreshAnalysisForCurrentPosition];
}

- (void)loadPGN:(NSString *)pgnText {
    (void)self.view;
    CKPGNParseResult *res = [CKChessPosition parsePGN:pgnText];
    if (!res) return;
    _position = [[CKChessPosition alloc] initWithFEN:res.initialFEN chess960:res.isChess960];
    _fenHistory = [NSMutableArray arrayWithObject:[_position fen]];
    _sanHistory = [NSMutableArray array];
    CKPGNMoveNode *n = res.rootNode.children.count > 0 ? res.rootNode.children[0] : nil;
    while (n) {
        NSString *san = [_position sanForUCIMove:n.uci] ?: (n.san ?: n.uci);
        if ([_position makeUCIMove:n.uci]) {
            [_sanHistory addObject:san ?: @""];
            [_fenHistory addObject:[_position fen]];
        }
        n = n.children.count > 0 ? n.children[0] : nil;
    }
    _currentPly = (NSInteger)_fenHistory.count - 1;
    _boardView.position = _position;
    [_boardView setLastMoveFrom:-1 to:-1];
    [self refreshMoveRibbon];
    [self refreshAnalysisForCurrentPosition];
}

- (void)jumpToPly:(NSInteger)ply {
    if (_fenHistory.count == 0) return;
    NSInteger clamped = MAX(0, MIN((NSInteger)_fenHistory.count - 1, ply));
    if (clamped == _currentPly) return;
    _currentPly = clamped;
    [_position setFEN:_fenHistory[clamped] chess960:_position.isChess960];
    [_boardView setLastMoveFrom:-1 to:-1];
    [_boardView setPosition:_position animated:NO];
    [self refreshMoveRibbon];
    [self refreshAnalysisForCurrentPosition];
}

- (void)appendCurrentPositionToHistoryWithSAN:(NSString *)san {
    if (_currentPly + 1 < (NSInteger)_fenHistory.count) {
        [_fenHistory removeObjectsInRange:NSMakeRange((NSUInteger)(_currentPly + 1), _fenHistory.count - (NSUInteger)(_currentPly + 1))];
    }
    if (_currentPly < (NSInteger)_sanHistory.count) {
        [_sanHistory removeObjectsInRange:NSMakeRange((NSUInteger)_currentPly, _sanHistory.count - (NSUInteger)_currentPly)];
    }
    [_sanHistory addObject:(san ?: @"")];
    [_fenHistory addObject:[_position fen]];
    _currentPly = (NSInteger)_fenHistory.count - 1;
    [self refreshMoveRibbon];
}

- (void)refreshMoveRibbon {
    for (UIView *sub in _moveRibbon.subviews) [sub removeFromSuperview];
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIFont *font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:12.0];
    CGFloat x = 6.0;
    if (_sanHistory.count == 0) {
        UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(8, 0, MAX(160, _moveRibbon.bounds.size.width - 16), 24)];
        hint.backgroundColor = [UIColor clearColor];
        hint.font = [UIFont fontWithName:@"HelveticaNeue-Italic" size:11.5] ?: [UIFont italicSystemFontOfSize:11.5];
        hint.textColor = [tm secondaryTextColor];
        hint.text = CKL(@"Play moves on the board or tap Import (PGN / FEN)");
        [_moveRibbon addSubview:hint];
        _moveRibbon.contentSize = CGSizeMake(CGRectGetMaxX(hint.frame) + 8, 24);
        return;
    }
    CGFloat activeMaxX = 0.0;
    for (NSInteger i = 0; i < (NSInteger)_sanHistory.count; ++i) {
        NSString *txt = (i % 2 == 0)
            ? [NSString stringWithFormat:@"%ld.%@", (long)(i / 2 + 1), _sanHistory[i]]
            : _sanHistory[i];
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        [btn setTitle:txt forState:UIControlStateNormal];
        BOOL isCurrent = ((i + 1) == _currentPly);
        [btn setTitleColor:isCurrent ? [tm accentTextColor] : [tm notationTextColor] forState:UIControlStateNormal];
        btn.backgroundColor = isCurrent ? [tm accentColor] : [UIColor clearColor];
        btn.layer.cornerRadius = 3.0;
        btn.titleLabel.font = font;
        btn.tag = i + 1;
        [btn addTarget:self action:@selector(ribbonPlyTapped:) forControlEvents:UIControlEventTouchUpInside];
        CGSize s = [txt sizeWithFont:font];
        btn.frame = CGRectMake(x, 2, s.width + 10, 20);
        [_moveRibbon addSubview:btn];
        x += s.width + 12;
        if (isCurrent) activeMaxX = x;
    }
    _moveRibbon.contentSize = CGSizeMake(x + 8, 24);
    if (activeMaxX > _moveRibbon.bounds.size.width && _moveRibbon.bounds.size.width > 0) {
        [_moveRibbon setContentOffset:CGPointMake(activeMaxX - _moveRibbon.bounds.size.width, 0) animated:YES];
    }
}

- (void)ribbonPlyTapped:(UIButton *)sender {
    [self jumpToPly:sender.tag];
}

- (void)boardView:(CKBoardView *)boardView didAttemptMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar {
    NSString *uci = [_position resolveLegalUCIMoveFrom:fromSq to:toSq promotion:promoChar];
    if (!uci) return;
    NSString *san = [_position sanForUCIMove:uci] ?: uci;
    [_position makeUCIMove:uci];
    [self appendCurrentPositionToHistoryWithSAN:san];
    [_boardView setLastMoveFrom:fromSq to:toSq];
    [_boardView setPosition:_position animated:YES];
    [[CKSoundManager sharedManager] playSound:CKSoundMove];
    [self refreshAnalysisForCurrentPosition];
}

- (void)modeChanged:(UISegmentedControl *)sender {
    [self refreshAnalysisForCurrentPosition];
}

- (void)toolTapped:(UIButton *)sender {
    if (sender.tag == 0) {
        [self jumpToPly:0];
    } else if (sender.tag == 1) {
        [self jumpToPly:_currentPly - 1];
    } else if (sender.tag == 2) {
        [self jumpToPly:_currentPly + 1];
    } else if (sender.tag == 3) {
        [self jumpToPly:(NSInteger)_fenHistory.count - 1];
    } else if (sender.tag == 4) {
        _boardView.flipped = !_boardView.flipped;
        _evalBar.flipped = _boardView.flipped;
    } else if (sender.tag == 5) {
        if (_engineRunning) {
            [[CKLocalStockfish sharedEngine] stopSearch];
            _engineRunning = NO;
            [_boardView clearAnnotations];
        } else {
            _modeSegment.selectedSegmentIndex = 0;
            [self refreshAnalysisForCurrentPosition];
        }
    }
}

- (void)importTapped {
    [CKAlert showActionSheetWithTitle:CKL(@"Board & Import")
                               inView:self.view
                          cancelTitle:CKL(@"Cancel")
                     destructiveTitle:nil
                          otherTitles:@[CKL(@"Paste PGN"), CKL(@"Paste FEN"), CKL(@"Copy Current FEN"), CKL(@"Load Lichess Study ID"), CKL(@"Play vs. Stockfish from Here"), _boardView.arrowDrawingMode ? CKL(@"Disable Arrow Drawing") : CKL(@"Draw Arrows"), CKL(@"Reset to Start Position")]
                           completion:^(NSInteger idx, BOOL isCancel, BOOL isDest) {
        if (isCancel) return;
        if (idx == 0) {
            [CKAlert showTextInputWithTitle:CKL(@"Load PGN") message:CKL(@"Paste PGN moves:") placeholder:@"1. e4 e5 2. Nf3..." cancelTitle:CKL(@"Cancel") confirmTitle:CKL(@"Load") completion:^(BOOL confirmed, NSString *text) {
                if (confirmed && text.length > 0) [self loadPGN:text];
            }];
        } else if (idx == 1) {
            [CKAlert showTextInputWithTitle:CKL(@"Load FEN") message:CKL(@"Paste FEN string:") placeholder:@"rnbqkbnr/..." cancelTitle:CKL(@"Cancel") confirmTitle:CKL(@"Load") completion:^(BOOL confirmed, NSString *text) {
                if (confirmed && text.length > 0) [self loadFEN:text chess960:NO];
            }];
        } else if (idx == 2) {
            NSString *fen = [self.position fen] ?: @"";
            [[UIPasteboard generalPasteboard] setString:fen];
            [CKAlert showAlertWithTitle:CKL(@"FEN Copied") message:fen cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        } else if (idx == 3) {
            [CKAlert showTextInputWithTitle:CKL(@"Lichess Study") message:CKL(@"Enter 8-char Study ID:") placeholder:@"e.g. XyZ12345" cancelTitle:CKL(@"Cancel") confirmTitle:CKL(@"Load") completion:^(BOOL confirmed, NSString *text) {
                if (confirmed && text.length > 0) {
                    [[CKLichessAPI sharedAPI] getStudyPGN:text completion:^(NSString *pgn, NSError *error) {
                        if (pgn.length > 0) {
                            [self loadPGN:pgn];
                        } else {
                            [CKAlert showAlertWithTitle:CKL(@"Study Not Found")
                                                message:error.localizedDescription ?: CKL(@"Could not load study PGN.")
                                            cancelTitle:CKL(@"OK")
                                           confirmTitle:nil
                                             completion:nil];
                        }
                    }];
                }
            }];
        } else if (idx == 4) {
            [[CKLocalStockfish sharedEngine] stopSearch];
            self.engineRunning = NO;
            CKGameVC *game = [CKGameVC stockfishGameWithColor:self.position.sideToMove elo:1600 time:600.0 increment:5.0];
            game.initialFEN = [self.position fen];
            game.isChess960 = self.position.isChess960;
            [[CKRootContainerVC sharedRoot] presentGameViewController:game];
        } else if (idx == 5) {
            self.boardView.arrowDrawingMode = !self.boardView.arrowDrawingMode;
        } else if (idx == 6) {
            [self.position resetToStartPos];
            self.fenHistory = [NSMutableArray arrayWithObject:[self.position fen]];
            self.sanHistory = [NSMutableArray array];
            self.currentPly = 0;
            self.boardView.position = self.position;
            [self.boardView setLastMoveFrom:-1 to:-1];
            [self refreshMoveRibbon];
            [self refreshAnalysisForCurrentPosition];
        }
    }];
}

- (void)refreshAnalysisForCurrentPosition {
    if ([[CKFairPlayGuard sharedGuard] isAnalysisLocked]) return;
    [[CKLocalStockfish sharedEngine] stopSearch];
    _engineRunning = NO;
    [_pvLines removeAllObjects];
    _explorerMoves = nil;
    _tablebaseBanner.hidden = YES;
    _engineInfoLabel.text = @"";
    [_linesTable reloadData];

    [_boardView clearAnnotations];
    NSString *fen = [_position fen];
    // Count pieces for <=7 piece Syzygy tablebase check
    int pieces = 0;
    for (int sq = 0; sq < 64; ++sq) {
        if ([_position pieceCodeAtSquare:sq]) ++pieces;
    }
    if (pieces <= 7) {
        __weak typeof(self) weakSelf = self;
        [[CKLichessAPI sharedAPI] getTablebaseForFEN:fen completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s || ![[s.position fen] isEqualToString:fen]) return;
            if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
                NSString *cat = jsonObject[@"category"] ?: @"";
                NSNumber *dtz = jsonObject[@"dtz"];
                s.tablebaseBanner.text = [NSString stringWithFormat:@"Tablebase: %@ (DTZ %@)", [cat uppercaseString], dtz ?: @"-"];
                s.tablebaseBanner.hidden = NO;
            }
        }];
    }

    NSInteger mode = _modeSegment.selectedSegmentIndex;
    if (mode == 0) {
        _engineRunning = YES;
        __weak typeof(self) weakSelf = self;
        NSInteger stm = _position.sideToMove;
        [[CKLocalStockfish sharedEngine] startAnalysisForFEN:fen moves:nil multiPV:3 chess960:_position.isChess960 infoHandler:^(CKStockfishInfo *info) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s || !s.engineRunning || info.multiPV < 1 || info.multiPV > 3 || ![[s.position fen] isEqualToString:fen]) return;
            NSInteger whiteCP = (stm == 0) ? info.scoreCP : -info.scoreCP;
            NSInteger whiteMate = (stm == 0) ? info.mateIn : -info.mateIn;
            NSString *firstMove = info.pvUCI.count > 0 ? info.pvUCI[0] : nil;
            if (info.multiPV == 1) {
                [s.evalBar setEvaluationCP:whiteCP isMate:info.isMate mateIn:whiteMate animated:YES];
                s.engineInfoLabel.text = [NSString stringWithFormat:@"Depth %ld  •  %llu nodes  •  %ld nps",
                                          (long)info.depth, info.nodes, (long)info.nps];
                if (firstMove.length >= 4) {
                    NSInteger f = [CKChessPosition squareFromName:[firstMove substringWithRange:NSMakeRange(0, 2)]];
                    NSInteger t = [CKChessPosition squareFromName:[firstMove substringWithRange:NSMakeRange(2, 2)]];
                    [s.boardView setAnnotations:@[[CKBoardAnnotation arrowFrom:f to:t color:CKAnnotationGreen]]];
                }
            }
            NSString *scoreStr = info.isMate
                ? [NSString stringWithFormat:@"# %ld", (long)whiteMate]
                : [NSString stringWithFormat:@"%+.2f", (double)whiteCP / 100.0];
            NSArray *sans = [CKChessPosition sanListFromUCIMoves:info.pvUCI initialFEN:fen chess960:s.position.isChess960];
            NSDictionary *row = @{
                @"pvIdx": @(info.multiPV),
                @"title": [NSString stringWithFormat:@"%@ (d%ld)", scoreStr, (long)info.depth],
                @"detail": [sans componentsJoinedByString:@" "],
                @"firstUCI": firstMove ?: @""
            };
            while ((NSInteger)s.pvLines.count < info.multiPV) [s.pvLines addObject:@{}];
            s.pvLines[info.multiPV - 1] = row;
            [s.linesTable reloadData];
        }];
    } else if (mode == 1) {
        __weak typeof(self) weakSelf = self;
        [[CKLichessAPI sharedAPI] getCloudEvalForFEN:fen multiPV:3 completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s || ![[s.position fen] isEqualToString:fen] || s.modeSegment.selectedSegmentIndex != 1) return;
            if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
                NSArray *pvs = jsonObject[@"pvs"] ?: @[];
                [s.pvLines removeAllObjects];
                for (NSInteger i = 0; i < (NSInteger)pvs.count; ++i) {
                    NSDictionary *pv = pvs[i];
                    NSInteger cp = [pv[@"cp"] integerValue];
                    BOOL isMate = (pv[@"mate"] != nil);
                    NSInteger mate = [pv[@"mate"] integerValue];
                    if (i == 0) [s.evalBar setEvaluationCP:cp isMate:isMate mateIn:mate animated:YES];
                    NSString *movesStr = pv[@"moves"] ?: @"";
                    NSArray *ucis = [movesStr componentsSeparatedByString:@" "];
                    NSArray *sans = [CKChessPosition sanListFromUCIMoves:ucis initialFEN:fen chess960:s.position.isChess960];
                    [s.pvLines addObject:@{
                        @"title": isMate ? [NSString stringWithFormat:@"#%ld", (long)mate] : [NSString stringWithFormat:@"%+.2f (Cloud)", cp / 100.0],
                        @"detail": [sans componentsJoinedByString:@" "],
                        @"firstUCI": ucis.count > 0 ? ucis[0] : @""
                    }];
                }
                [s.linesTable reloadData];
            }
        }];
    } else if (mode == 2) {
        __weak typeof(self) weakSelf = self;
        [[CKLichessAPI sharedAPI] getExplorerMastersForFEN:fen completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s || ![[s.position fen] isEqualToString:fen] || s.modeSegment.selectedSegmentIndex != 2) return;
            if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
                id movesObj = jsonObject[@"moves"];
                s.explorerMoves = [movesObj isKindOfClass:[NSArray class]] ? (NSArray *)movesObj : @[];
                [s.linesTable reloadData];
            }
        }];
    } else {
        __weak typeof(self) weakSelf = self;
        [[CKLichessAPI sharedAPI] getExplorerLichessForFEN:fen completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s || ![[s.position fen] isEqualToString:fen] || s.modeSegment.selectedSegmentIndex != 3) return;
            if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
                id movesObj = jsonObject[@"moves"];
                s.explorerMoves = [movesObj isKindOfClass:[NSArray class]] ? (NSArray *)movesObj : @[];
                [s.linesTable reloadData];
            }
        }];
    }
}

#pragma mark - TableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (_modeSegment.selectedSegmentIndex >= 2) ? _explorerMoves.count : _pvLines.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ACell"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"ACell"];
    CKThemeManager *tm = [CKThemeManager sharedManager];
    cell.backgroundColor = (indexPath.row % 2 == 0) ? [tm notationPaperColor] : [tm notationAltRowColor];
    cell.textLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:12.0]
        ?: [UIFont fontWithName:@"CourierNewPS-BoldMT" size:12.0]
        ?: [UIFont boldSystemFontOfSize:12.0];
    cell.textLabel.textColor = [tm notationTextColor];
    cell.detailTextLabel.textColor = [tm secondaryTextColor];

    if (_modeSegment.selectedSegmentIndex >= 2) {
        if (indexPath.row >= 0 && indexPath.row < (NSInteger)_explorerMoves.count) {
            NSDictionary *m = _explorerMoves[indexPath.row];
            if ([m isKindOfClass:[NSDictionary class]]) {
                NSInteger w = [m[@"white"] integerValue];
                NSInteger d = [m[@"draws"] integerValue];
                NSInteger b = [m[@"black"] integerValue];
                NSInteger tot = MAX(1, w + d + b);
                cell.textLabel.text = [NSString stringWithFormat:@"%@  (%ld games)", m[@"san"] ?: @"", (long)tot];
                cell.detailTextLabel.text = [NSString stringWithFormat:@"W %ld%%  D %ld%%  B %ld%%", (long)(w * 100 / tot), (long)(d * 100 / tot), (long)(b * 100 / tot)];
            }
        }
    } else {
        if (indexPath.row >= 0 && indexPath.row < (NSInteger)_pvLines.count) {
            NSDictionary *row = _pvLines[indexPath.row];
            if ([row isKindOfClass:[NSDictionary class]]) {
                cell.textLabel.text = row[@"title"] ?: @"...";
                cell.detailTextLabel.text = row[@"detail"] ?: @"";
            }
        }
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uci = nil;
    if (_modeSegment.selectedSegmentIndex >= 2) {
        if (indexPath.row >= 0 && indexPath.row < (NSInteger)_explorerMoves.count && [_explorerMoves[indexPath.row] isKindOfClass:[NSDictionary class]]) {
            uci = _explorerMoves[indexPath.row][@"uci"];
        }
    } else {
        if (indexPath.row >= 0 && indexPath.row < (NSInteger)_pvLines.count && [_pvLines[indexPath.row] isKindOfClass:[NSDictionary class]]) {
            uci = _pvLines[indexPath.row][@"firstUCI"];
        }
    }
    if ([uci isKindOfClass:[NSString class]] && uci.length >= 4) {
        NSString *san = [_position sanForUCIMove:uci] ?: uci;
        if ([_position makeUCIMove:uci]) {
            [self appendCurrentPositionToHistoryWithSAN:san];
            NSInteger f = [CKChessPosition squareFromName:[uci substringWithRange:NSMakeRange(0, 2)]];
            NSInteger t = [CKChessPosition squareFromName:[uci substringWithRange:NSMakeRange(2, 2)]];
            [_boardView setLastMoveFrom:f to:t];
            [_boardView setPosition:_position animated:YES];
            [[CKSoundManager sharedManager] playSound:CKSoundMove];
            [self refreshAnalysisForCurrentPosition];
        }
    }
}

#pragma mark - Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isLandscape = (sz.width > sz.height);
    CGFloat navH = 0.0;

    if (isLandscape) {
        CGFloat boardSz = sz.height - navH - 20;
        _evalBar.frame = CGRectMake(8, navH + 10, 14, boardSz);
        _boardView.frame = CGRectMake(26, navH + 10, boardSz, boardSz);
        CGFloat rx = 34 + boardSz;
        CGFloat rw = sz.width - rx - 10;
        _modeSegment.frame = CGRectMake(rx, navH + 10, rw, 28);
        _moveRibbon.frame = CGRectMake(rx, navH + 42, rw, 24);
        _engineInfoLabel.frame = CGRectMake(rx, navH + 68, rw, 16);
        _tablebaseBanner.frame = CGRectMake(rx, navH + 86, rw, 20);
        _toolbar.frame = CGRectMake(rx, sz.height - 44, rw, 34);
        CGFloat tableY = _tablebaseBanner.hidden ? (navH + 86) : (navH + 108);
        _linesTable.frame = CGRectMake(rx, tableY, rw, MAX(60, _toolbar.frame.origin.y - tableY - 6));
    } else {
        CGFloat boardSz = MIN(sz.width - 24, sz.height - navH - 226);
        CGFloat bx = (sz.width - boardSz - 16) * 0.5 + 16;
        _evalBar.frame = CGRectMake(bx - 16, navH + 4, 14, boardSz);
        _boardView.frame = CGRectMake(bx, navH + 4, boardSz, boardSz);
        _modeSegment.frame = CGRectMake(8, navH + boardSz + 8, sz.width - 16, 28);
        _moveRibbon.frame = CGRectMake(8, navH + boardSz + 40, sz.width - 16, 24);
        _engineInfoLabel.frame = CGRectMake(8, navH + boardSz + 66, sz.width - 16, 16);
        _tablebaseBanner.frame = CGRectMake(8, navH + boardSz + 84, sz.width - 16, 20);
        _toolbar.frame = CGRectMake(8, sz.height - 40, sz.width - 16, 34);
        CGFloat tableY = _tablebaseBanner.hidden ? (navH + boardSz + 84) : (navH + boardSz + 106);
        _linesTable.frame = CGRectMake(8, tableY, sz.width - 16, MAX(44, _toolbar.frame.origin.y - tableY - 6));
    }

    NSArray *toolSubviews = _toolbar.subviews;
    NSInteger count = (NSInteger)toolSubviews.count;
    if (count > 0) {
        CGFloat tw = _toolbar.bounds.size.width;
        CGFloat gap = 6.0;
        CGFloat bw = (tw - gap * (count - 1)) / count;
        for (NSInteger i = 0; i < count; ++i) {
            ((UIView *)toolSubviews[i]).frame = CGRectMake(i * (bw + gap), 0, bw, _toolbar.bounds.size.height);
        }
    }

    _fairPlayLockOverlay.frame = CGRectInset(self.view.bounds, 24, 80);
    _fairPlayLockLabel.frame = CGRectInset(_fairPlayLockOverlay.bounds, 20, 20);
}

@end
