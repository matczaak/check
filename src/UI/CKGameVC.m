#import "CKGameVC.h"
#import "CKThemeManager.h"
#import "CKSoundManager.h"
#import "CKChromeControls.h"
#import "CKLocalStockfish.h"
#import "CKFairPlayGuard.h"
#import "CKRootContainerVC.h"
#import "CKAnalysisVC.h"
#import "CKLichessAPI.h"
#import "CKAuthManager.h"
#import "CKPlayerProfilePopup.h"
#import <QuartzCore/QuartzCore.h>

@interface CKGameChatVC : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, copy) NSString *gameId;
@property (nonatomic, strong) NSMutableArray *messages;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) CKBrassButton *sendBtn;
@property (nonatomic, assign) CGFloat keyboardHeight;
- (void)reloadMessages;
@end

@implementation CKGameChatVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Game Chat");
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [tm backgroundColor];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(closeTapped)];

    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.backgroundColor = [tm notationPaperColor];
    _tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.view addSubview:_tableView];

    _inputField = [[UITextField alloc] initWithFrame:CGRectZero];
    _inputField.borderStyle = UITextBorderStyleRoundedRect;
    _inputField.placeholder = CKL(@"Message...");
    _inputField.returnKeyType = UIReturnKeySend;
    _inputField.delegate = self;
    [self.view addSubview:_inputField];

    _sendBtn = [CKBrassButton buttonWithTitle:CKL(@"Send") style:CKButtonStyleBrass];
    [_sendBtn addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_sendBtn];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(keyboardWillShow:)
                                                 name:UIKeyboardWillShowNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)keyboardWillShow:(NSNotification *)note {
    CGRect kbFrame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect localKb = [self.view convertRect:kbFrame fromView:nil];
    _keyboardHeight = MAX(0.0, CGRectGetHeight(self.view.bounds) - CGRectGetMinY(localKb));
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (void)keyboardWillHide:(NSNotification *)note {
    _keyboardHeight = 0.0;
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (void)reloadMessages {
    [_tableView reloadData];
    if (_messages.count > 0) {
        NSIndexPath *last = [NSIndexPath indexPathForRow:(NSInteger)_messages.count - 1 inSection:0];
        [_tableView scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:YES];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    CGFloat barH = 44.0;
    CGFloat bottomY = MAX(barH, sz.height - _keyboardHeight);
    _tableView.frame = CGRectMake(0, 0, sz.width, bottomY - barH);
    _inputField.frame = CGRectMake(8, bottomY - barH + 6, sz.width - 84, 32);
    _sendBtn.frame = CGRectMake(sz.width - 70, bottomY - barH + 6, 62, 32);
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)sendTapped {
    NSString *txt = [_inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (txt.length == 0 || _gameId.length == 0) return;
    _inputField.text = @"";
    [[CKLichessAPI sharedAPI] sendChat:txt room:@"player" gameId:_gameId completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _messages.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *msg = _messages[indexPath.row];
    NSString *text = [msg[@"text"] isKindOfClass:[NSString class]] ? msg[@"text"] : @"";
    CGFloat maxW = MAX(160.0, tableView.bounds.size.width - 32.0);
    CGSize sz = [text sizeWithFont:[UIFont fontWithName:@"HelveticaNeue" size:13.0]
                 constrainedToSize:CGSizeMake(maxW, 1000.0)
                     lineBreakMode:NSLineBreakByWordWrapping];
    return MAX(44.0, ceilf(sz.height) + 28.0);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ChatCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"ChatCell"];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    CKThemeManager *tm = [CKThemeManager sharedManager];
    cell.backgroundColor = [tm notationPaperColor];
    NSDictionary *msg = _messages[indexPath.row];
    cell.textLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.0];
    cell.textLabel.textColor = [tm accentColor];
    cell.textLabel.text = msg[@"username"] ?: @"Player";
    cell.detailTextLabel.font = [UIFont fontWithName:@"HelveticaNeue" size:13.0];
    cell.detailTextLabel.textColor = [tm notationTextColor];
    cell.detailTextLabel.numberOfLines = 0;
    cell.detailTextLabel.text = msg[@"text"] ?: @"";
    return cell;
}

@end

static NSString * const kCKSavedLocalGameKey = @"CKSavedLocalGameStateV1";

@interface CKGameVC () <CKBoardViewDelegate, UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) CKBoardView *boardView;
@property (nonatomic, strong) UIView *topPlateView;
@property (nonatomic, strong) UIImageView *topFlagView;
@property (nonatomic, strong) UILabel *topNameLabel;
@property (nonatomic, strong) UILabel *topMaterialLabel;
@property (nonatomic, strong) CKClockView *topClockView;

@property (nonatomic, strong) UIView *bottomPlateView;
@property (nonatomic, strong) UIImageView *bottomFlagView;
@property (nonatomic, strong) UILabel *bottomNameLabel;
@property (nonatomic, strong) UILabel *bottomMaterialLabel;
@property (nonatomic, strong) CKClockView *bottomClockView;

@property (nonatomic, copy) NSString *whiteTitle;
@property (nonatomic, copy) NSString *blackTitle;
@property (nonatomic, copy) NSString *whiteFlagCode;
@property (nonatomic, copy) NSString *blackFlagCode;
@property (nonatomic, copy) NSString *whiteUserId;
@property (nonatomic, copy) NSString *blackUserId;

@property (nonatomic, strong) CKLeatherPanel *inspectorPanel;
@property (nonatomic, strong) UITableView *notationTable;
@property (nonatomic, strong) UIScrollView *phoneMoveRibbon;
@property (nonatomic, strong) UIView *actionToolbar;

@property (nonatomic, strong) CKChessPosition *livePosition;
@property (nonatomic, strong) NSMutableArray *uciHistory;
@property (nonatomic, strong) NSMutableArray *sanHistory;
@property (nonatomic, strong) NSMutableArray *fenHistory;
@property (nonatomic, assign) NSInteger viewPly; // -1 = live, 0..count = reviewing
@property (nonatomic, assign) BOOL gameFinished;
@property (nonatomic, copy) NSString *resultText;
@property (nonatomic, assign) BOOL engineThinking;
@property (nonatomic, assign) NSUInteger engineRequestToken;
@property (nonatomic, weak) CKGameChatVC *presentedChatVC;
@property (nonatomic, assign) BOOL promptedDrawOffer;
@property (nonatomic, assign) BOOL promptedTakebackOffer;
@property (nonatomic, assign) BOOL opponentOfferedDraw;
@property (nonatomic, assign) BOOL opponentOfferedTakeback;

@property (nonatomic, assign) double whiteTime;
@property (nonatomic, assign) double blackTime;
@property (nonatomic, strong) NSTimer *clockTimer;
@property (nonatomic, assign) NSTimeInterval lastTickTimestamp;
@property (nonatomic, assign) BOOL lowTimeBeepedWhite;
@property (nonatomic, assign) BOOL lowTimeBeepedBlack;
@property (nonatomic, strong) CKNDJSONStream *boardStream;
@property (nonatomic, strong) NSMutableArray *chatMessages;
@property (nonatomic, copy) NSArray *pendingResumeUCIs;
@property (nonatomic, assign) double pendingResumeWhiteTime;
@property (nonatomic, assign) double pendingResumeBlackTime;
@property (nonatomic, assign) BOOL hasPendingResumeClocks;
@end

@implementation CKGameVC

+ (instancetype)passAndPlayGameWithTime:(double)seconds increment:(double)inc tabletopFlip:(BOOL)tabletopFlip {
    CKGameVC *vc = [[CKGameVC alloc] init];
    vc.gameMode = CKGameModePassAndPlay;
    vc.playerColor = -1;
    vc.tabletopRotateBlack = tabletopFlip;
    vc.whiteName = @"White";
    vc.blackName = @"Black";
    vc.initialSeconds = seconds;
    vc.incrementSeconds = inc;
    return vc;
}

+ (instancetype)stockfishGameWithColor:(NSInteger)playerColor elo:(NSInteger)elo time:(double)seconds increment:(double)inc {
    CKGameVC *vc = [[CKGameVC alloc] init];
    vc.gameMode = CKGameModeLocalStockfish;
    vc.playerColor = playerColor;
    vc.stockfishElo = elo;
    vc.whiteName = (playerColor == 0) ? @"You" : [NSString stringWithFormat:@"Stockfish 11 (%ld)", (long)elo];
    vc.blackName = (playerColor == 1) ? @"You" : [NSString stringWithFormat:@"Stockfish 11 (%ld)", (long)elo];
    vc.initialSeconds = seconds;
    vc.incrementSeconds = inc;
    return vc;
}

+ (BOOL)hasSavedLocalGame {
    NSDictionary *saved = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kCKSavedLocalGameKey];
    if (![saved isKindOfClass:[NSDictionary class]]) return NO;
    NSArray *ucis = saved[@"uciHistory"];
    return ([ucis isKindOfClass:[NSArray class]] && ucis.count > 0);
}

+ (void)clearSavedLocalGame {
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:kCKSavedLocalGameKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

+ (instancetype)resumeSavedLocalGame {
    NSDictionary *saved = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kCKSavedLocalGameKey];
    if (![saved isKindOfClass:[NSDictionary class]]) return nil;
    CKGameVC *vc = [[CKGameVC alloc] init];
    vc.gameMode = (CKGameMode)[saved[@"gameMode"] integerValue];
    vc.playerColor = [saved[@"playerColor"] integerValue];
    vc.stockfishElo = [saved[@"stockfishElo"] integerValue];
    vc.tabletopRotateBlack = [saved[@"tabletopRotateBlack"] boolValue];
    vc.whiteName = saved[@"whiteName"] ?: @"White";
    vc.blackName = saved[@"blackName"] ?: @"Black";
    vc.initialSeconds = [saved[@"initialSeconds"] doubleValue];
    vc.incrementSeconds = [saved[@"incrementSeconds"] doubleValue];
    vc.isChess960 = [saved[@"isChess960"] boolValue];
    NSString *fen = saved[@"initialFEN"];
    vc.initialFEN = (fen.length > 0) ? fen : nil;
    vc.pendingResumeUCIs = [saved[@"uciHistory"] isKindOfClass:[NSArray class]] ? saved[@"uciHistory"] : @[];
    vc.pendingResumeWhiteTime = [saved[@"whiteTime"] doubleValue];
    vc.pendingResumeBlackTime = [saved[@"blackTime"] doubleValue];
    vc.hasPendingResumeClocks = YES;
    return vc;
}

- (void)saveLocalGameState {
    if (_gameMode == CKGameModeOnlineLive || _gameFinished || _uciHistory.count == 0) return;
    NSDictionary *payload = @{
        @"gameMode": @(_gameMode),
        @"playerColor": @(_playerColor),
        @"stockfishElo": @(_stockfishElo),
        @"tabletopRotateBlack": @(_tabletopRotateBlack),
        @"whiteName": _whiteName ?: @"White",
        @"blackName": _blackName ?: @"Black",
        @"initialSeconds": @(_initialSeconds),
        @"incrementSeconds": @(_incrementSeconds),
        @"whiteTime": @(_whiteTime),
        @"blackTime": @(_blackTime),
        @"isChess960": @(_isChess960),
        @"initialFEN": _initialFEN ?: @"",
        @"uciHistory": [_uciHistory copy]
    };
    [[NSUserDefaults standardUserDefaults] setObject:payload forKey:kCKSavedLocalGameKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _uciHistory = [NSMutableArray array];
        _sanHistory = [NSMutableArray array];
        _fenHistory = [NSMutableArray array];
        _viewPly = -1;
        _playerColor = 0;
        _initialSeconds = 600.0;
        _incrementSeconds = 0.0;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    NSString *startFEN = (_initialFEN.length > 0)
        ? _initialFEN
        : @"rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";
    _livePosition = [[CKChessPosition alloc] initWithFEN:startFEN chess960:_isChess960];
    [_fenHistory addObject:[_livePosition fen]];

    _whiteTime = _initialSeconds;
    _blackTime = _initialSeconds;

    self.title = (_gameMode == CKGameModePassAndPlay) ? CKL(@"Pass & Play") :
                 (_gameMode == CKGameModeLocalStockfish) ? CKL(@"vs. Stockfish 11") : CKL(@"Live Game");
    if (_gameMode == CKGameModeOnlineLive) {
        UIBarButtonItem *menuItem = [[UIBarButtonItem alloc] initWithTitle:@"•••"
                                                                     style:UIBarButtonItemStylePlain
                                                                    target:self
                                                                    action:@selector(gameMenuTapped)];
        UIBarButtonItem *chatItem = [[UIBarButtonItem alloc] initWithTitle:CKL(@"Chat")
                                                                     style:UIBarButtonItemStylePlain
                                                                    target:self
                                                                    action:@selector(chatTapped)];
        self.navigationItem.rightBarButtonItems = @[menuItem, chatItem];
    } else {
        self.navigationItem.rightBarButtonItems = nil;
    }

    _boardView = [[CKBoardView alloc] initWithFrame:CGRectZero];
    _boardView.delegate = self;
    _boardView.position = _livePosition;
    _boardView.flipped = (_playerColor == 1);
    _boardView.tabletopFlipBlackPieces = _tabletopRotateBlack;
    _boardView.allowedColor = (_gameMode == CKGameModePassAndPlay) ? -1 : _playerColor;
    _boardView.allowPremoves = (_gameMode != CKGameModePassAndPlay);
    [self.view addSubview:_boardView];

    _topPlateView = [self buildPlayerPlateWithFlagView:&_topFlagView nameLabel:&_topNameLabel materialLabel:&_topMaterialLabel clockView:&_topClockView];
    _bottomPlateView = [self buildPlayerPlateWithFlagView:&_bottomFlagView nameLabel:&_bottomNameLabel materialLabel:&_bottomMaterialLabel clockView:&_bottomClockView];
    if (_gameMode == CKGameModeOnlineLive) {
        UITapGestureRecognizer *topTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(topPlayerPlateTapped)];
        [_topPlateView addGestureRecognizer:topTap];
        UITapGestureRecognizer *botTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bottomPlayerPlateTapped)];
        [_bottomPlateView addGestureRecognizer:botTap];
    }
    [self.view addSubview:_topPlateView];
    [self.view addSubview:_bottomPlateView];

    _inspectorPanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_inspectorPanel];

    _notationTable = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _notationTable.dataSource = self;
    _notationTable.delegate = self;
    _notationTable.separatorStyle = UITableViewCellSeparatorStyleNone;
    [_inspectorPanel addSubview:_notationTable];

    _phoneMoveRibbon = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _phoneMoveRibbon.showsHorizontalScrollIndicator = NO;
    [self.view addSubview:_phoneMoveRibbon];

    _actionToolbar = [[UIView alloc] initWithFrame:CGRectZero];
    [self buildActionButtons];
    [self.view addSubview:_actionToolbar];

    [self applyTheme];
    if (_pendingResumeUCIs.count > 0) {
        NSInteger lastFrom = -1, lastTo = -1;
        for (NSString *uci in _pendingResumeUCIs) {
            CKChessPosition *before = [_livePosition copy];
            NSString *san = [before sanForUCIMove:uci];
            for (CKMoveObj *m in [before legalMoves]) {
                if ([m.uci isEqualToString:uci]) {
                    lastFrom = m.fromSquare;
                    lastTo = m.displayToSquare;
                    break;
                }
            }
            if ([_livePosition makeUCIMove:uci]) {
                [_uciHistory addObject:uci];
                [_sanHistory addObject:(san ?: uci)];
                [_fenHistory addObject:[_livePosition fen]];
            }
        }
        if (_hasPendingResumeClocks) {
            _whiteTime = _pendingResumeWhiteTime;
            _blackTime = _pendingResumeBlackTime;
        }
        if (lastFrom >= 0 && lastTo >= 0) {
            [_boardView setLastMoveFrom:lastFrom to:lastTo];
        }
        _boardView.position = _livePosition;
        [self refreshNotationAndRibbon];
        _pendingResumeUCIs = nil;
    }
    [self refreshPlayerPlates];
    if (_gameMode != CKGameModeOnlineLive) {
        [self startClockIfNeeded];
    }

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];

    if (_gameMode == CKGameModeLocalStockfish && _livePosition.sideToMove != _playerColor) {
        [self triggerStockfishMove];
    } else if (_gameMode == CKGameModeOnlineLive && _onlineGameId.length > 0) {
        _chatMessages = [NSMutableArray array];
        [[CKFairPlayGuard sharedGuard] registerActiveOnlineGame:_onlineGameId];
        __weak typeof(self) weakSelf = self;
        _boardStream = [[CKLichessAPI sharedAPI] streamBoardGame:_onlineGameId
                                                         handler:^(NSDictionary *json) {
            dispatch_async(dispatch_get_main_queue(), ^{
                __strong typeof(weakSelf) s = weakSelf;
                if (!s) return;
                NSString *type = json[@"type"];
                if ([type isEqualToString:@"gameFull"]) {
                    [s applyOnlineGameFull:json];
                } else if ([type isEqualToString:@"gameState"]) {
                    [s applyOnlineGameState:json];
                } else if ([type isEqualToString:@"chatLine"]) {
                    [s appendOnlineChatLine:json];
                }
            });
        } errorHandler:^(NSError *error, NSInteger statusCode) {
            // Reconnects automatically unless TLS error
        }];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = YES;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = NO;
    [CKPlayerProfilePopup dismissInContainer:self.view];
    if (self.isMovingFromParentViewController || self.isBeingDismissed) {
        [self saveLocalGameState];
        [_clockTimer invalidate];
        _clockTimer = nil;
        [_boardStream stop];
        _boardStream = nil;
        if (_gameMode == CKGameModeOnlineLive && _onlineGameId.length > 0) {
            [[CKFairPlayGuard sharedGuard] unregisterActiveOnlineGame:_onlineGameId];
        }
        if (_gameMode == CKGameModeLocalStockfish) {
            [[CKLocalStockfish sharedEngine] stopSearch];
            _engineThinking = NO;
        }
        if ([[CKRootContainerVC sharedRoot] activeGameVC] == self) {
            [[CKRootContainerVC sharedRoot] dismissGameViewController];
        }
    }
}

- (void)dealloc {
    [_clockTimer invalidate];
    [_boardStream stop];
    if (_gameMode == CKGameModeOnlineLive && _onlineGameId.length > 0) {
        [[CKFairPlayGuard sharedGuard] unregisterActiveOnlineGame:_onlineGameId];
    }
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    if (_gameMode == CKGameModeLocalStockfish) {
        [[CKLocalStockfish sharedEngine] stopSearch];
    }
}

- (UIView *)buildPlayerPlateWithFlagView:(UIImageView * __strong *)flagView
                               nameLabel:(UILabel * __strong *)nameLbl
                           materialLabel:(UILabel * __strong *)matLbl
                               clockView:(CKClockView * __strong *)clkView {
    UIView *v = [[UIView alloc] initWithFrame:CGRectZero];
    v.layer.cornerRadius = 6.0;
    v.layer.borderWidth = 1.0;

    UIImageView *fv = [[UIImageView alloc] initWithFrame:CGRectZero];
    fv.contentMode = UIViewContentModeScaleAspectFit;
    fv.hidden = YES;
    [v addSubview:fv];
    *flagView = fv;

    UILabel *nl = [[UILabel alloc] initWithFrame:CGRectZero];
    nl.backgroundColor = [UIColor clearColor];
    nl.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0];
    nl.adjustsFontSizeToFitWidth = YES;
    nl.minimumScaleFactor = 0.75;
    [v addSubview:nl];
    *nameLbl = nl;

    UILabel *ml = [[UILabel alloc] initWithFrame:CGRectZero];
    ml.backgroundColor = [UIColor clearColor];
    ml.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:11.0];
    [v addSubview:ml];
    *matLbl = ml;

    CKClockView *cv = [[CKClockView alloc] initWithFrame:CGRectZero];
    [v addSubview:cv];
    *clkView = cv;

    return v;
}

- (void)buildActionButtons {
    NSArray *titles = @[@"|<", @"<", @">", @">|", CKL(@"Flip"), (_gameMode == CKGameModeOnlineLive) ? CKL(@"Resign") : CKL(@"Undo")];
    for (NSInteger i = 0; i < (NSInteger)titles.count; ++i) {
        CKButtonStyle st = (i == 5 && _gameMode == CKGameModeOnlineLive) ? CKButtonStyleCrimson : CKButtonStyleWalnut;
        CKBrassButton *btn = [CKBrassButton buttonWithTitle:titles[i] style:st];
        btn.tag = i;
        btn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.0];
        [btn addTarget:self action:@selector(actionTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_actionToolbar addSubview:btn];
    }
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [UIColor clearColor];
    for (UIView *v in @[_topPlateView, _bottomPlateView]) {
        v.backgroundColor = [tm cardColor];
        v.layer.borderColor = [tm cardBorderColor].CGColor;
    }
    _topNameLabel.textColor = [tm primaryTextColor];
    _bottomNameLabel.textColor = [tm primaryTextColor];
    _topMaterialLabel.textColor = [tm secondaryTextColor];
    _bottomMaterialLabel.textColor = [tm secondaryTextColor];
    _notationTable.backgroundColor = [tm notationPaperColor];
    _phoneMoveRibbon.backgroundColor = [tm notationPaperColor];
    [_notationTable reloadData];
}

- (void)backTapped {
    [self saveLocalGameState];
    if (_gameMode == CKGameModeLocalStockfish) {
        [[CKLocalStockfish sharedEngine] stopSearch];
    }
    if (_gameMode == CKGameModeOnlineLive && _onlineGameId.length > 0) {
        [[CKFairPlayGuard sharedGuard] unregisterActiveOnlineGame:_onlineGameId];
    }
    [_clockTimer invalidate];
    [[CKRootContainerVC sharedRoot] dismissGameViewController];
}

- (void)chatTapped {
    if (!_chatMessages) _chatMessages = [NSMutableArray array];
    CKGameChatVC *chatVC = [[CKGameChatVC alloc] init];
    chatVC.gameId = _onlineGameId;
    chatVC.messages = _chatMessages;
    _presentedChatVC = chatVC;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:chatVC];
    [self presentViewController:nav animated:YES completion:nil];
}

- (NSString *)buildPGNString {
    NSMutableString *pgn = [NSMutableString string];
    [pgn appendFormat:@"[Event \"%@\"]\n", (_gameMode == CKGameModeOnlineLive) ? @"Lichess Game" : @"Check Offline Game"];
    [pgn appendFormat:@"[White \"%@\"]\n", _whiteName ?: @"White"];
    [pgn appendFormat:@"[Black \"%@\"]\n", _blackName ?: @"Black"];
    if (_initialFEN.length > 0) {
        [pgn appendFormat:@"[FEN \"%@\"]\n[SetUp \"1\"]\n", _initialFEN];
    }
    NSString *res = @"*";
    if (_gameFinished && _resultText.length > 0) {
        if ([_resultText rangeOfString:@"White wins"].location != NSNotFound) res = @"1-0";
        else if ([_resultText rangeOfString:@"Black wins"].location != NSNotFound) res = @"0-1";
        else if ([_resultText rangeOfString:@"Draw" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                 [_resultText rangeOfString:@"Stalemate" options:NSCaseInsensitiveSearch].location != NSNotFound) res = @"1/2-1/2";
    }
    [pgn appendFormat:@"[Result \"%@\"]\n\n", res];

    for (NSInteger i = 0; i < (NSInteger)_sanHistory.count; ++i) {
        if (i % 2 == 0) {
            [pgn appendFormat:@"%ld. %@ ", (long)(i / 2 + 1), _sanHistory[i]];
        } else {
            [pgn appendFormat:@"%@ ", _sanHistory[i]];
        }
    }
    [pgn appendString:res];
    return pgn;
}

- (void)topPlayerPlateTapped {
    if (_gameMode != CKGameModeOnlineLive) return;
    BOOL flipped = _boardView.flipped;
    NSString *uid = flipped ? (_whiteUserId ?: _whiteName) : (_blackUserId ?: _blackName);
    NSString *t = flipped ? _whiteTitle : _blackTitle;
    NSString *f = flipped ? _whiteFlagCode : _blackFlagCode;
    [CKPlayerProfilePopup showForUsername:uid title:t flagCode:f fromView:_topNameLabel inContainer:self.view];
}

- (void)bottomPlayerPlateTapped {
    if (_gameMode != CKGameModeOnlineLive) return;
    BOOL flipped = _boardView.flipped;
    NSString *uid = flipped ? (_blackUserId ?: _blackName) : (_whiteUserId ?: _whiteName);
    NSString *t = flipped ? _blackTitle : _whiteTitle;
    NSString *f = flipped ? _blackFlagCode : _whiteFlagCode;
    [CKPlayerProfilePopup showForUsername:uid title:t flagCode:f fromView:_bottomNameLabel inContainer:self.view];
}

- (void)gameMenuTapped {
    if (_gameMode == CKGameModeOnlineLive && _onlineGameId.length > 0 && !_gameFinished) {
        NSMutableArray *opts = [NSMutableArray array];
        NSMutableArray *actions = [NSMutableArray array];

        if (_opponentOfferedDraw) {
            [opts addObject:CKL(@"Accept Draw")];
            [actions addObject:@"draw_yes"];
            [opts addObject:CKL(@"Decline Draw")];
            [actions addObject:@"draw_no"];
        } else {
            [opts addObject:CKL(@"Offer Draw")];
            [actions addObject:@"draw_yes"];
        }

        if (_opponentOfferedTakeback) {
            [opts addObject:CKL(@"Accept Takeback")];
            [actions addObject:@"tb_yes"];
            [opts addObject:CKL(@"Decline Takeback")];
            [actions addObject:@"tb_no"];
        } else {
            [opts addObject:CKL(@"Request Takeback")];
            [actions addObject:@"tb_yes"];
        }

        if (_uciHistory.count < 2) {
            [opts addObject:CKL(@"Abort Game")];
            [actions addObject:@"abort"];
        }

        [CKAlert showActionSheetWithTitle:CKL(@"Game Options")
                                   inView:self.view
                              cancelTitle:CKL(@"Cancel")
                         destructiveTitle:nil
                              otherTitles:opts
                               completion:^(NSInteger idx, BOOL isCancel, BOOL isDest) {
            if (isCancel || idx < 0 || idx >= (NSInteger)actions.count) return;
            NSString *act = actions[idx];
            if ([act isEqualToString:@"draw_yes"]) {
                [[CKLichessAPI sharedAPI] respondDraw:YES gameId:self.onlineGameId completion:nil];
            } else if ([act isEqualToString:@"draw_no"]) {
                [[CKLichessAPI sharedAPI] respondDraw:NO gameId:self.onlineGameId completion:nil];
            } else if ([act isEqualToString:@"tb_yes"]) {
                [[CKLichessAPI sharedAPI] respondTakeback:YES gameId:self.onlineGameId completion:nil];
            } else if ([act isEqualToString:@"tb_no"]) {
                [[CKLichessAPI sharedAPI] respondTakeback:NO gameId:self.onlineGameId completion:nil];
            } else if ([act isEqualToString:@"abort"]) {
                [[CKLichessAPI sharedAPI] abortGame:self.onlineGameId completion:nil];
            }
        }];
    }
}

- (void)actionTapped:(UIButton *)sender {
    switch (sender.tag) {
        case 0: [self stepToPly:0]; break;
        case 1: [self stepToPly:(_viewPly < 0 ? (NSInteger)_sanHistory.count - 1 : MAX(0, _viewPly - 1))]; break;
        case 2: [self stepToPly:(_viewPly < 0 ? -1 : (_viewPly + 1 >= (NSInteger)_sanHistory.count ? -1 : _viewPly + 1))]; break;
        case 3: [self stepToPly:-1]; break;
        case 4:
            _boardView.flipped = !_boardView.flipped;
            [self refreshPlayerPlates];
            break;
        case 5:
            if (_gameMode == CKGameModeOnlineLive) {
                [CKAlert showAlertWithTitle:CKL(@"Resign Game?")
                                    message:CKL(@"Are you sure you want to resign?")
                                cancelTitle:CKL(@"Cancel")
                               confirmTitle:CKL(@"Resign")
                                 completion:^(BOOL confirmed) {
                    if (confirmed) {
                        self.gameFinished = YES;
                        self.resultText = @"Resigned";
                        self.boardView.interactive = NO;
                        [self.clockTimer invalidate];
                        self.clockTimer = nil;
                        if (self.onlineGameId.length > 0) {
                            [[CKLichessAPI sharedAPI] resignGame:self.onlineGameId completion:nil];
                            [[CKFairPlayGuard sharedGuard] unregisterActiveOnlineGame:self.onlineGameId];
                        }
                    }
                }];
            } else {
                [self performOfflineUndo];
            }
            break;
    }
}

- (void)stepToPly:(NSInteger)ply {
    if (ply < 0 || ply >= (NSInteger)_fenHistory.count - 1) {
        _viewPly = -1;
        _boardView.position = _livePosition;
        _boardView.interactive = !_gameFinished;
    } else {
        _viewPly = ply;
        CKChessPosition *reviewPos = [[CKChessPosition alloc] initWithFEN:_fenHistory[ply] chess960:_isChess960];
        _boardView.position = reviewPos;
        _boardView.interactive = NO;
    }
}

- (void)performOfflineUndo {
    if (_gameFinished || _uciHistory.count == 0) return;
    _engineRequestToken++;
    if (_gameMode == CKGameModeLocalStockfish && _engineThinking) {
        [[CKLocalStockfish sharedEngine] stopSearch];
        _engineThinking = NO;
    }
    NSInteger pops = (_gameMode == CKGameModeLocalStockfish && _uciHistory.count >= 2 && _livePosition.sideToMove == _playerColor) ? 2 : 1;
    for (NSInteger i = 0; i < pops && _uciHistory.count > 0; ++i) {
        [_uciHistory removeLastObject];
        [_sanHistory removeLastObject];
        [_fenHistory removeLastObject];
    }
    NSString *fen = _fenHistory.lastObject;
    [_livePosition setFEN:fen chess960:_isChess960];
    _viewPly = -1;
    _boardView.position = _livePosition;
    _boardView.interactive = YES;
    [_boardView setLastMoveFrom:-1 to:-1];
    [self refreshNotationAndRibbon];
    [self refreshPlayerPlates];
}

#pragma mark - CKBoardViewDelegate

- (void)boardView:(CKBoardView *)boardView didAttemptMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar {
    if (_gameFinished || _viewPly >= 0) return;
    NSString *uci = [_livePosition resolveLegalUCIMoveFrom:fromSq to:toSq promotion:promoChar];
    if (!uci) return;

    [self applyMoveUCI:uci animated:NO];

    if (_gameMode == CKGameModeOnlineLive && _onlineGameId.length > 0) {
        [[CKLichessAPI sharedAPI] sendMove:uci gameId:_onlineGameId offeringDraw:NO completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
            if (statusCode >= 400) {
                // Server rejected move; next gameState will resync
            }
        }];
    } else if (!_gameFinished && _gameMode == CKGameModeLocalStockfish && _livePosition.sideToMove != _playerColor) {
        [self triggerStockfishMove];
    }
}

- (void)tryExecutePremoveIfReady {
    if (_gameFinished || _boardView.premoveFrom < 0 || _livePosition.sideToMove != _playerColor) return;
    NSInteger pf = _boardView.premoveFrom;
    NSInteger pt = _boardView.premoveTo;
    NSString *pp = _boardView.premovePromo;
    [_boardView clearPremove];
    NSString *preUCI = [_livePosition resolveLegalUCIMoveFrom:pf to:pt promotion:pp];
    if (!preUCI) return;

    [self applyMoveUCI:preUCI animated:YES];
    if (_gameMode == CKGameModeOnlineLive && _onlineGameId.length > 0) {
        [[CKLichessAPI sharedAPI] sendMove:preUCI gameId:_onlineGameId offeringDraw:NO completion:nil];
    } else if (!_gameFinished && _gameMode == CKGameModeLocalStockfish && _livePosition.sideToMove != _playerColor) {
        [self triggerStockfishMove];
    }
}

- (void)applyMoveUCI:(NSString *)uci animated:(BOOL)animated {
    [self applyMoveUCI:uci animated:animated playSound:YES updateClock:(_gameMode != CKGameModeOnlineLive) refreshUI:YES];
}

- (void)applyMoveUCI:(NSString *)uci
            animated:(BOOL)animated
           playSound:(BOOL)playSound
         updateClock:(BOOL)updateClock
           refreshUI:(BOOL)refreshUI {
    CKChessPosition *before = [_livePosition copy];
    NSString *san = [before sanForUCIMove:uci];
    CKMoveObj *matched = nil;
    for (CKMoveObj *m in [before legalMoves]) {
        if ([m.uci isEqualToString:uci]) {
            matched = m;
            break;
        }
    }

    if (![_livePosition makeUCIMove:uci]) return;

    // Increment clock for mover in local games (online server sends authoritative wtime/btime)
    if (updateClock && _initialSeconds > 0 && _uciHistory.count > 0) {
        if (before.sideToMove == 0) _whiteTime += _incrementSeconds;
        else _blackTime += _incrementSeconds;
    }

    [_uciHistory addObject:uci];
    [_sanHistory addObject:(san ?: uci)];
    [_fenHistory addObject:[_livePosition fen]];

    _viewPly = -1;
    if (matched) {
        [_boardView setLastMoveFrom:matched.fromSquare to:matched.displayToSquare];
    }
    if (refreshUI) {
        [_boardView setPosition:_livePosition animated:animated];
    }

    if (playSound) {
        CKSoundEffect sfx = CKSoundMove;
        if ([_livePosition isInCheck]) sfx = CKSoundCheck;
        else if (matched.isCastling) sfx = CKSoundCastle;
        else if (matched.isCapture) sfx = CKSoundCapture;
        [[CKSoundManager sharedManager] playSound:sfx];
    }

    if (refreshUI) {
        [self refreshNotationAndRibbon];
        [self refreshPlayerPlates];
        [self checkGameEnd];
    }
}

- (void)triggerStockfishMove {
    if (_gameFinished || _engineThinking) return;
    _engineThinking = YES;
    NSUInteger reqToken = ++_engineRequestToken;
    NSString *fen = [_livePosition fen];
    NSInteger movetime = (_stockfishElo < 1200) ? 500 : (_stockfishElo < 1800 ? 750 : 1100);
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.16 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || s.gameFinished || s.engineRequestToken != reqToken) return;
        [[CKLocalStockfish sharedEngine] requestBestMoveForFEN:fen
                                                         moves:nil
                                                    movetimeMs:movetime
                                                           elo:s.stockfishElo
                                                      chess960:s.isChess960
                                                    completion:^(NSString *bestMoveUCI) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf || strongSelf.engineRequestToken != reqToken) return;
            strongSelf.engineThinking = NO;
            if (bestMoveUCI.length >= 4 && !strongSelf.gameFinished) {
                [strongSelf applyMoveUCI:bestMoveUCI animated:YES];
                [strongSelf tryExecutePremoveIfReady];
            }
        }];
    });
}

+ (void)openPGNInAnalysis:(NSString *)pgn dismissVC:(UIViewController *)gameVC {
    if (pgn.length == 0) return;
    CKRootContainerVC *root = [CKRootContainerVC sharedRoot];
    if (gameVC && root.activeGameVC == gameVC) {
        [root dismissGameViewController];
    }
    [root presentAnalysisWithPGN:pgn];
}

- (void)showGameOverAlertWithTitle:(NSString *)title message:(NSString *)msg {
    NSString *pgn = [self buildPGNString];
    __weak typeof(self) weakSelf = self;
    [CKAlert showAlertWithTitle:title
                        message:msg
                    cancelTitle:CKL(@"OK")
                   confirmTitle:CKL(@"Analyze")
                     completion:^(BOOL confirmed) {
        if (confirmed) {
            [CKGameVC openPGNInAnalysis:pgn dismissVC:weakSelf];
        }
    }];
}

- (void)checkGameEnd {
    if (_gameMode == CKGameModeOnlineLive) return;
    NSString *title = nil;
    NSString *msg = nil;
    if ([_livePosition isCheckmate]) {
        title = CKL(@"Checkmate");
        msg = (_livePosition.sideToMove == 0) ? CKL(@"Black wins by checkmate.") : CKL(@"White wins by checkmate.");
    } else if ([_livePosition isStalemate]) {
        title = CKL(@"Draw");
        msg = CKL(@"Game drawn by stalemate.");
    } else if ([_livePosition isInsufficientMaterial]) {
        title = CKL(@"Draw");
        msg = CKL(@"Draw by insufficient material.");
    } else if ([_livePosition isThreefoldRepetition]) {
        title = CKL(@"Draw");
        msg = CKL(@"Draw by threefold repetition.");
    } else if ([_livePosition isFiftyMoveDraw]) {
        title = CKL(@"Draw");
        msg = CKL(@"Draw by 50-move rule.");
    }

    if (title) {
        _gameFinished = YES;
        _resultText = msg;
        _boardView.interactive = NO;
        [_clockTimer invalidate];
        if (_gameMode != CKGameModeOnlineLive) {
            [CKGameVC clearSavedLocalGame];
        }
        [[CKSoundManager sharedManager] playSound:CKSoundGameOver];
        [self showGameOverAlertWithTitle:title message:msg];
    }
}

#pragma mark - Clocks & Plates

- (void)startClockIfNeeded {
    if (_initialSeconds <= 0) return;
    [_clockTimer invalidate];
    _lastTickTimestamp = [NSDate timeIntervalSinceReferenceDate];
    _clockTimer = [CKWeakTimerTarget scheduledTimerWithTimeInterval:0.1
                                                              target:self
                                                            selector:@selector(clockTick:)
                                                             repeats:YES];
}

- (void)pauseClockForBackground {
    [self saveLocalGameState];
    if (_gameMode == CKGameModeLocalStockfish && _engineThinking) {
        [[CKLocalStockfish sharedEngine] stopSearch];
        _engineThinking = NO;
    }
    if (_gameMode != CKGameModeOnlineLive && _clockTimer) {
        [_clockTimer invalidate];
        _clockTimer = nil;
    }
}

- (void)resumeClockFromBackground {
    _lastTickTimestamp = [NSDate timeIntervalSinceReferenceDate];
    if (_gameMode == CKGameModeOnlineLive) {
        if (!_gameFinished && _boardStream && !_boardStream.isActive) {
            [_boardStream start];
        }
        return;
    }
    if (_gameMode == CKGameModeLocalStockfish && !_gameFinished && _livePosition.sideToMove != _playerColor && !_engineThinking) {
        [self triggerStockfishMove];
    }
    if (!_gameFinished && _initialSeconds > 0 && !_clockTimer) {
        [self startClockIfNeeded];
    }
}

- (void)clockTick:(NSTimer *)timer {
    if (_gameFinished || _uciHistory.count == 0) {
        _lastTickTimestamp = [NSDate timeIntervalSinceReferenceDate];
        return;
    }
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    NSTimeInterval dt = now - _lastTickTimestamp;
    _lastTickTimestamp = now;

    if (_livePosition.sideToMove == 0) {
        _whiteTime = MAX(0.0, _whiteTime - dt);
        if (_whiteTime < 20.0 && !_lowTimeBeepedWhite) {
            _lowTimeBeepedWhite = YES;
            [[CKSoundManager sharedManager] playSound:CKSoundLowTime];
        }
        if (_whiteTime <= 0.0 && _gameMode != CKGameModeOnlineLive) {
            _gameFinished = YES;
            _resultText = @"Black wins on time.";
            _boardView.interactive = NO;
            [_clockTimer invalidate];
            [CKGameVC clearSavedLocalGame];
            [[CKSoundManager sharedManager] playSound:CKSoundGameOver];
            [self showGameOverAlertWithTitle:CKL(@"Time Out") message:CKL(@"Black wins on time.")];
        }
    } else {
        _blackTime = MAX(0.0, _blackTime - dt);
        if (_blackTime < 20.0 && !_lowTimeBeepedBlack) {
            _lowTimeBeepedBlack = YES;
            [[CKSoundManager sharedManager] playSound:CKSoundLowTime];
        }
        if (_blackTime <= 0.0 && _gameMode != CKGameModeOnlineLive) {
            _gameFinished = YES;
            _resultText = @"White wins on time.";
            _boardView.interactive = NO;
            [_clockTimer invalidate];
            [CKGameVC clearSavedLocalGame];
            [[CKSoundManager sharedManager] playSound:CKSoundGameOver];
            [self showGameOverAlertWithTitle:CKL(@"Time Out") message:CKL(@"White wins on time.")];
        }
    }
    [self refreshClockViews];
}

- (NSAttributedString *)attributedPlayerLabelWithName:(NSString *)name title:(NSString *)title rating:(NSInteger)rating {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIFont *font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0] ?: [UIFont boldSystemFontOfSize:13.0];
    NSMutableAttributedString *attr = [[NSMutableAttributedString alloc] init];
    if (title.length > 0) {
        UIColor *tCol = [title isEqualToString:@"BOT"]
            ? [UIColor colorWithRed:0.74 green:0.48 blue:0.94 alpha:1.0]
            : [tm accentColor];
        [attr appendAttributedString:[[NSAttributedString alloc] initWithString:[title stringByAppendingString:@" "]
                                                                     attributes:@{
                                                                         NSFontAttributeName: font,
                                                                         NSForegroundColorAttributeName: tCol
                                                                     }]];
    }
    NSString *body = (rating > 0)
        ? [NSString stringWithFormat:@"%@ (%ld)", name ?: @"", (long)rating]
        : (name ?: @"");
    [attr appendAttributedString:[[NSAttributedString alloc] initWithString:body
                                                                 attributes:@{
                                                                     NSFontAttributeName: font,
                                                                     NSForegroundColorAttributeName: [tm primaryTextColor]
                                                                 }]];
    return attr;
}

- (void)refreshPlayerPlates {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL flipped = _boardView.flipped;
    NSString *topN = flipped ? _whiteName : _blackName;
    NSString *botN = flipped ? _blackName : _whiteName;
    NSString *topT = flipped ? _whiteTitle : _blackTitle;
    NSString *botT = flipped ? _blackTitle : _whiteTitle;
    NSString *topF = flipped ? _whiteFlagCode : _blackFlagCode;
    NSString *botF = flipped ? _blackFlagCode : _whiteFlagCode;
    NSInteger topR = flipped ? _whiteRating : _blackRating;
    NSInteger botR = flipped ? _blackRating : _whiteRating;

    _topNameLabel.attributedText = [self attributedPlayerLabelWithName:topN title:topT rating:topR];
    _bottomNameLabel.attributedText = [self attributedPlayerLabelWithName:botN title:botT rating:botR];

    _topFlagView.image = [tm flagImageForCountryCode:topF];
    _topFlagView.hidden = (_topFlagView.image == nil);
    _bottomFlagView.image = [tm flagImageForCountryCode:botF];
    _bottomFlagView.hidden = (_bottomFlagView.image == nil);

    NSInteger bal = [_livePosition materialBalance];
    NSInteger topColor = flipped ? 0 : 1;
    NSInteger adv = (topColor == 0) ? bal : -bal;
    _topMaterialLabel.text = (adv > 0 && [tm showMaterial]) ? [NSString stringWithFormat:@"+%ld", (long)adv] : @"";
    _bottomMaterialLabel.text = (adv < 0 && [tm showMaterial]) ? [NSString stringWithFormat:@"+%ld", (long)(-adv)] : @"";

    [self layoutPlayerPlate:_topPlateView flag:_topFlagView name:_topNameLabel mat:_topMaterialLabel clock:_topClockView];
    [self layoutPlayerPlate:_bottomPlateView flag:_bottomFlagView name:_bottomNameLabel mat:_bottomMaterialLabel clock:_bottomClockView];
    [self refreshClockViews];
}

- (void)refreshClockViews {
    BOOL flipped = _boardView.flipped;
    NSInteger stm = _livePosition.sideToMove;
    double topSec = flipped ? _whiteTime : _blackTime;
    double botSec = flipped ? _blackTime : _whiteTime;
    BOOL topActive = (!_gameFinished && _uciHistory.count > 0 && stm == (flipped ? 0 : 1));
    BOOL botActive = (!_gameFinished && _uciHistory.count > 0 && stm == (flipped ? 1 : 0));

    _topClockView.remainingSeconds = topSec;
    _bottomClockView.remainingSeconds = botSec;
    _topClockView.active = topActive;
    _bottomClockView.active = botActive;

    _topClockView.layer.borderWidth = (topActive && _initialSeconds > 0 && topSec < 10.0) ? 2.0 : 0.0;
    _topClockView.layer.borderColor = [UIColor redColor].CGColor;
    _bottomClockView.layer.borderWidth = (botActive && _initialSeconds > 0 && botSec < 10.0) ? 2.0 : 0.0;
    _bottomClockView.layer.borderColor = [UIColor redColor].CGColor;
}

- (void)refreshNotationAndRibbon {
    [_notationTable reloadData];
    NSInteger rows = (_sanHistory.count + 1) / 2;
    if (rows > 0) {
        [_notationTable scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:rows - 1 inSection:0]
                              atScrollPosition:UITableViewScrollPositionBottom
                                      animated:YES];
    }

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
        btn.frame = CGRectMake(x, 2, s.width + 10, 24);
        [_phoneMoveRibbon addSubview:btn];
        x += s.width + 12;
    }
    _phoneMoveRibbon.contentSize = CGSizeMake(x + 8, 28);
    if (x > _phoneMoveRibbon.bounds.size.width && _phoneMoveRibbon.bounds.size.width > 0) {
        [_phoneMoveRibbon setContentOffset:CGPointMake(x - _phoneMoveRibbon.bounds.size.width, 0) animated:YES];
    }
}

- (void)ribbonMoveTapped:(UIButton *)sender {
    [self stepToPly:sender.tag];
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (_sanHistory.count + 1) / 2;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 26.0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MoveRow"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"MoveRow"];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    CKThemeManager *tm = [CKThemeManager sharedManager];
    cell.backgroundColor = (indexPath.row % 2 == 0) ? [tm notationPaperColor] : [tm notationAltRowColor];
    NSInteger wIdx = indexPath.row * 2;
    NSInteger bIdx = wIdx + 1;
    NSString *wSan = (wIdx < (NSInteger)_sanHistory.count) ? _sanHistory[wIdx] : @"";
    NSString *bSan = (bIdx < (NSInteger)_sanHistory.count) ? _sanHistory[bIdx] : @"";
    cell.textLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:12.0];
    cell.textLabel.textColor = [tm notationTextColor];
    cell.textLabel.text = [NSString stringWithFormat:@"%2ld. %-8@ %@", (long)(indexPath.row + 1), wSan, bSan];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [self stepToPly:MIN((NSInteger)_sanHistory.count, indexPath.row * 2 + 1)];
}

#pragma mark - Universal Adaptive Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
    BOOL isLandscape = (sz.width > sz.height);

    if (isPad && isLandscape) {
        _phoneMoveRibbon.hidden = YES;
        _inspectorPanel.hidden = NO;
        _topPlateView.hidden = NO;
        _bottomPlateView.hidden = NO;

        CGFloat dockW = 270.0;
        CGFloat margin = 14.0;
        BOOL leftHanded = [[CKThemeManager sharedManager] leftHandedIPad];
        CGFloat boardAvailW = sz.width - dockW - margin * 3;
        CGFloat boardSz = MIN(boardAvailW, sz.height - margin * 2);
        CGFloat boardX = leftHanded ? (dockW + margin * 2) : margin;
        CGFloat dockX = leftHanded ? margin : (sz.width - dockW - margin);

        _boardView.frame = CGRectMake(boardX, (sz.height - boardSz) * 0.5, boardSz, boardSz);
        _topPlateView.frame = CGRectMake(dockX, margin, dockW, 56);
        _bottomPlateView.frame = CGRectMake(dockX, sz.height - margin - 56, dockW, 56);
        _actionToolbar.frame = CGRectMake(dockX, sz.height - margin - 56 - 42, dockW, 34);
        _inspectorPanel.frame = CGRectMake(dockX, margin + 64, dockW, MAX(80, _actionToolbar.frame.origin.y - (margin + 72)));
        _notationTable.frame = CGRectInset(_inspectorPanel.bounds, 8, 8);
    } else if (isPad && !isLandscape) {
        _phoneMoveRibbon.hidden = YES;
        _inspectorPanel.hidden = NO;
        _topPlateView.hidden = NO;
        _bottomPlateView.hidden = NO;

        CGFloat plateH = 54.0;
        CGFloat bottomH = 128.0;
        CGFloat availH = sz.height - plateH * 2 - bottomH - 24;
        CGFloat boardSz = MIN(sz.width - 24, availH);
        CGFloat bx = (sz.width - boardSz) * 0.5;
        CGFloat by = plateH + 10;

        _topPlateView.frame = CGRectMake(bx, 6, boardSz, plateH - 4);
        _boardView.frame = CGRectMake(bx, by, boardSz, boardSz);
        _bottomPlateView.frame = CGRectMake(bx, by + boardSz + 6, boardSz, plateH - 4);
        _actionToolbar.frame = CGRectMake(bx, by + boardSz + plateH + 8, boardSz, 34);
        _inspectorPanel.frame = CGRectMake(bx, _actionToolbar.frame.origin.y + 40, boardSz, MAX(60, sz.height - (_actionToolbar.frame.origin.y + 46)));
        _notationTable.frame = CGRectInset(_inspectorPanel.bounds, 8, 6);
    } else if (!isPad && !isLandscape) {
        // iPhone Portrait (320x568 or 320x480)
        BOOL compact480 = (sz.height < 460.0);
        CGFloat plateH = compact480 ? 28.0 : 34.0;
        CGFloat ribbonH = compact480 ? 24.0 : 28.0;
        CGFloat toolH = compact480 ? 32.0 : 36.0;

        _inspectorPanel.hidden = YES;
        _phoneMoveRibbon.hidden = NO;

        CGFloat boardSz = MIN(sz.width, sz.height - plateH * 2 - ribbonH - toolH - 8);
        CGFloat bx = (sz.width - boardSz) * 0.5;
        _topPlateView.frame = CGRectMake(4, 2, sz.width - 8, plateH);
        _boardView.frame = CGRectMake(bx, plateH + 4, boardSz, boardSz);
        _bottomPlateView.frame = CGRectMake(4, _boardView.frame.origin.y + boardSz + 2, sz.width - 8, plateH);
        _phoneMoveRibbon.frame = CGRectMake(0, _bottomPlateView.frame.origin.y + plateH + 2, sz.width, ribbonH);
        _actionToolbar.frame = CGRectMake(4, sz.height - toolH - 2, sz.width - 8, toolH);
    } else {
        // iPhone Landscape (568x320 or 480x320)
        _phoneMoveRibbon.hidden = YES;
        _inspectorPanel.hidden = NO;

        CGFloat margin = 8.0;
        CGFloat boardSz = sz.height - margin * 2;
        _boardView.frame = CGRectMake(margin, margin, boardSz, boardSz);
        CGFloat rx = boardSz + margin * 2;
        CGFloat rw = sz.width - rx - margin;
        _topPlateView.frame = CGRectMake(rx, margin, rw, 34);
        _bottomPlateView.frame = CGRectMake(rx, margin + 38, rw, 34);
        _actionToolbar.frame = CGRectMake(rx, sz.height - margin - 34, rw, 34);
        _inspectorPanel.frame = CGRectMake(rx, margin + 78, rw, MAX(40, _actionToolbar.frame.origin.y - (margin + 84)));
        _notationTable.frame = CGRectInset(_inspectorPanel.bounds, 4, 4);
    }

    [self layoutPlayerPlate:_topPlateView flag:_topFlagView name:_topNameLabel mat:_topMaterialLabel clock:_topClockView];
    [self layoutPlayerPlate:_bottomPlateView flag:_bottomFlagView name:_bottomNameLabel mat:_bottomMaterialLabel clock:_bottomClockView];
    [self layoutActionButtons];
}

- (void)layoutPlayerPlate:(UIView *)plate flag:(UIImageView *)fv name:(UILabel *)nl mat:(UILabel *)ml clock:(CKClockView *)clk {
    CGFloat w = plate.bounds.size.width;
    CGFloat h = plate.bounds.size.height;
    CGFloat clkW = MIN(104.0, w * 0.36);
    clk.compactMode = (h < 40.0);
    clk.frame = CGRectMake(w - clkW - 4, 3, clkW, h - 6);
    ml.frame = CGRectMake(w - clkW - 40, 2, 32, h - 4);
    CGFloat nameX = 8.0;
    if (!fv.hidden) {
        fv.frame = CGRectMake(8.0, floor((h - 14.0) * 0.5), 22.0, 14.0);
        nameX = 35.0;
    }
    nl.frame = CGRectMake(nameX, 2, MAX(40, w - clkW - 40 - nameX), h - 4);
}

- (void)layoutActionButtons {
    NSInteger count = _actionToolbar.subviews.count;
    if (count == 0) return;
    CGFloat w = _actionToolbar.bounds.size.width;
    CGFloat h = _actionToolbar.bounds.size.height;
    CGFloat gap = 4.0;
    CGFloat bw = (w - gap * (count - 1)) / count;
    for (NSInteger i = 0; i < count; ++i) {
        UIView *b = _actionToolbar.subviews[i];
        b.frame = CGRectMake(i * (bw + gap), 0, bw, h);
    }
}

#pragma mark - Online Hooks (M3)

- (void)applyOnlineGameFull:(NSDictionary *)fullDict {
    NSDictionary *white = fullDict[@"white"];
    NSDictionary *black = fullDict[@"black"];
    NSString *myUser = [[[CKAuthManager sharedManager] username] lowercaseString];

    self.whiteName = white[@"name"] ?: white[@"id"] ?: @"White";
    self.blackName = black[@"name"] ?: black[@"id"] ?: @"Black";
    self.whiteTitle = [white[@"title"] isKindOfClass:[NSString class]] ? white[@"title"] : nil;
    self.blackTitle = [black[@"title"] isKindOfClass:[NSString class]] ? black[@"title"] : nil;
    self.whiteRating = [white[@"rating"] integerValue];
    self.blackRating = [black[@"rating"] integerValue];

    NSString *wId = [white[@"id"] isKindOfClass:[NSString class]] ? [white[@"id"] lowercaseString] : nil;
    NSString *bId = [black[@"id"] isKindOfClass:[NSString class]] ? [black[@"id"] lowercaseString] : nil;
    self.whiteUserId = wId;
    self.blackUserId = bId;

    NSMutableArray *fetchIds = [NSMutableArray array];
    if (wId.length > 0) [fetchIds addObject:wId];
    if (bId.length > 0) [fetchIds addObject:bId];
    if (fetchIds.count > 0) {
        __weak typeof(self) weakSelf = self;
        [[CKLichessAPI sharedAPI] getUsersByIds:fetchIds completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s || statusCode != 200 || ![jsonObject isKindOfClass:[NSArray class]]) return;
            for (NSDictionary *u in (NSArray *)jsonObject) {
                if (![u isKindOfClass:[NSDictionary class]]) continue;
                NSString *uid = [u[@"id"] lowercaseString];
                NSString *flag = [u[@"profile"] isKindOfClass:[NSDictionary class]] ? u[@"profile"][@"flag"] : nil;
                NSString *uTitle = [u[@"title"] isKindOfClass:[NSString class]] ? u[@"title"] : nil;
                if (wId && [uid isEqualToString:wId]) {
                    if (flag.length >= 2) s.whiteFlagCode = flag;
                    if (uTitle.length > 0) s.whiteTitle = uTitle;
                }
                if (bId && [uid isEqualToString:bId]) {
                    if (flag.length >= 2) s.blackFlagCode = flag;
                    if (uTitle.length > 0) s.blackTitle = uTitle;
                }
            }
            [s refreshPlayerPlates];
        }];
    }
    if (myUser.length > 0) {
        if ([bId isEqualToString:myUser]) self.playerColor = 1;
        else if ([wId isEqualToString:myUser]) self.playerColor = 0;
    }
    _boardView.flipped = (self.playerColor == 1);
    _boardView.allowedColor = self.playerColor;

    id variant = fullDict[@"variant"];
    if ([variant isKindOfClass:[NSDictionary class]]) {
        self.isChess960 = [((NSDictionary *)variant)[@"key"] isEqualToString:@"chess960"];
    } else if ([variant isKindOfClass:[NSString class]]) {
        self.isChess960 = [((NSString *)variant) isEqualToString:@"chess960"];
    }
    NSString *initFen = fullDict[@"initialFen"];
    self.initialFEN = (initFen && ![initFen isEqualToString:@"startpos"]) ? initFen : nil;

    if (_uciHistory.count == 0) {
        NSString *startFEN = self.initialFEN ?: @"rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";
        [_livePosition setFEN:startFEN chess960:self.isChess960];
        [_fenHistory removeAllObjects];
        [_fenHistory addObject:[_livePosition fen]];
        _boardView.position = _livePosition;
    }

    NSDictionary *clock = fullDict[@"clock"];
    if ([clock isKindOfClass:[NSDictionary class]]) {
        self.initialSeconds = [clock[@"initial"] doubleValue] / 1000.0;
        self.incrementSeconds = [clock[@"increment"] doubleValue] / 1000.0;
    } else {
        self.initialSeconds = 0.0;
        self.incrementSeconds = 0.0;
    }

    self.title = [NSString stringWithFormat:@"%@ vs %@", self.whiteName, self.blackName];
    NSDictionary *state = fullDict[@"state"];
    if ([state isKindOfClass:[NSDictionary class]]) {
        [self applyOnlineGameState:state];
    }
    if (self.initialSeconds > 0 && !self.clockTimer && !self.gameFinished) {
        [self startClockIfNeeded];
    }
}

- (void)applyOnlineGameState:(NSDictionary *)stateDict {
    NSString *movesStr = stateDict[@"moves"] ?: @"";
    NSArray *moves = (movesStr.length > 0) ? [movesStr componentsSeparatedByString:@" "] : @[];

    if ([stateDict[@"wtime"] isKindOfClass:[NSNumber class]]) {
        _whiteTime = [stateDict[@"wtime"] doubleValue] / 1000.0;
    }
    if ([stateDict[@"btime"] isKindOfClass:[NSNumber class]]) {
        _blackTime = [stateDict[@"btime"] doubleValue] / 1000.0;
    }

    // Rebuild if server move list diverges or shrinks
    BOOL diverged = (moves.count < _uciHistory.count);
    if (!diverged && moves.count > 0 && _uciHistory.count > 0) {
        NSUInteger cmp = MIN(moves.count, _uciHistory.count);
        for (NSUInteger i = 0; i < cmp; ++i) {
            if (![moves[i] isEqualToString:_uciHistory[i]]) {
                diverged = YES;
                break;
            }
        }
    }
    if (diverged) {
        [_livePosition setFEN:_initialFEN ?: @"rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" chess960:_isChess960];
        [_uciHistory removeAllObjects];
        [_sanHistory removeAllObjects];
        [_fenHistory removeAllObjects];
        [_fenHistory addObject:[_livePosition fen]];
    }

    if (diverged && moves.count == 0) {
        _viewPly = -1;
        [_boardView setLastMoveFrom:-1 to:-1];
        [_boardView setPosition:_livePosition animated:NO];
        [self refreshNotationAndRibbon];
    } else {
        NSUInteger startCount = _uciHistory.count;
        for (NSUInteger i = startCount; i < moves.count; ++i) {
            BOOL isLast = (i == moves.count - 1);
            [self applyMoveUCI:moves[i] animated:isLast playSound:isLast updateClock:NO refreshUI:isLast];
        }
        if (diverged && _uciHistory.count < moves.count) {
            _viewPly = -1;
            [_boardView setPosition:_livePosition animated:NO];
            [self refreshNotationAndRibbon];
        }
    }

    [self tryExecutePremoveIfReady];

    NSString *status = stateDict[@"status"];
    if (status && ![status isEqualToString:@"started"] && ![status isEqualToString:@"created"] && !_gameFinished) {
        _gameFinished = YES;
        _boardView.interactive = NO;
        [_clockTimer invalidate];
        [[CKFairPlayGuard sharedGuard] unregisterActiveOnlineGame:_onlineGameId];
        [[CKSoundManager sharedManager] playSound:CKSoundGameOver];
        NSString *winner = [stateDict[@"winner"] isKindOfClass:[NSString class]] ? stateDict[@"winner"] : nil;
        NSString *msg = winner ? [NSString stringWithFormat:CKL(@"%@ wins (%@)."), [winner capitalizedString], status]
                               : [NSString stringWithFormat:CKL(@"Game ended (%@)."), status];
        _resultText = msg;
        [self showGameOverAlertWithTitle:CKL(@"Game Over") message:msg];
    }

    // Surface incoming opponent draw / takeback offers only while game is still active
    if (!_gameFinished && _onlineGameId.length > 0 && (_playerColor == 0 || _playerColor == 1)) {
        BOOL oppOfferedDraw = (_playerColor == 0)
            ? ([stateDict[@"bdraw"] isKindOfClass:[NSNumber class]] && [stateDict[@"bdraw"] boolValue])
            : ([stateDict[@"wdraw"] isKindOfClass:[NSNumber class]] && [stateDict[@"wdraw"] boolValue]);
        _opponentOfferedDraw = oppOfferedDraw;
        if (oppOfferedDraw && !_promptedDrawOffer) {
            _promptedDrawOffer = YES;
            NSString *gid = _onlineGameId;
            [CKAlert showAlertWithTitle:CKL(@"Draw Offer")
                                message:CKL(@"Your opponent offers a draw.")
                            cancelTitle:CKL(@"Decline")
                           confirmTitle:CKL(@"Accept")
                             completion:^(BOOL confirmed) {
                [[CKLichessAPI sharedAPI] respondDraw:confirmed gameId:gid completion:nil];
            }];
        } else if (!oppOfferedDraw) {
            _promptedDrawOffer = NO;
        }

        BOOL oppOfferedTakeback = (_playerColor == 0)
            ? ([stateDict[@"btakeback"] isKindOfClass:[NSNumber class]] && [stateDict[@"btakeback"] boolValue])
            : ([stateDict[@"wtakeback"] isKindOfClass:[NSNumber class]] && [stateDict[@"wtakeback"] boolValue]);
        _opponentOfferedTakeback = oppOfferedTakeback;
        if (oppOfferedTakeback && !_promptedTakebackOffer) {
            _promptedTakebackOffer = YES;
            NSString *gid = _onlineGameId;
            [CKAlert showAlertWithTitle:CKL(@"Takeback Request")
                                message:CKL(@"Your opponent requests a takeback.")
                            cancelTitle:CKL(@"Decline")
                           confirmTitle:CKL(@"Accept")
                             completion:^(BOOL confirmed) {
                [[CKLichessAPI sharedAPI] respondTakeback:confirmed gameId:gid completion:nil];
            }];
        } else if (!oppOfferedTakeback) {
            _promptedTakebackOffer = NO;
        }
    }

    [self refreshPlayerPlates];
}

- (void)appendOnlineChatLine:(NSDictionary *)chatDict {
    if (!_chatMessages) _chatMessages = [NSMutableArray array];
    [_chatMessages addObject:chatDict];
    [_presentedChatVC reloadMessages];
}

@end
