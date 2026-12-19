#import "CKClubVC.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKAuthManager.h"
#import "CKWiFiLoginServer.h"
#import "CKLichessAPI.h"
#import "CKDatabase.h"
#import "CKRootContainerVC.h"
#import "CKAnalysisVC.h"
#import "CKBoardView.h"
#import "CKChessBridge.h"
#import <QuartzCore/QuartzCore.h>

@interface CKClubBoardCell : UICollectionViewCell
@property (nonatomic, strong) CKBoardView *boardView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *detailLabel;
@end

@implementation CKClubBoardCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.layer.cornerRadius = 6.0;
        self.contentView.layer.borderWidth = 1.0;
        self.contentView.clipsToBounds = YES;

        _boardView = [[CKBoardView alloc] initWithFrame:CGRectZero];
        _boardView.interactive = NO;
        _boardView.allowPremoves = NO;
        _boardView.userInteractionEnabled = NO;
        [self.contentView addSubview:_boardView];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.backgroundColor = [UIColor clearColor];
        _titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:11.5];
        _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.contentView addSubview:_titleLabel];

        _detailLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _detailLabel.backgroundColor = [UIColor clearColor];
        _detailLabel.font = [UIFont fontWithName:@"HelveticaNeue" size:10.0];
        _detailLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.contentView addSubview:_detailLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat boardSz = w - 12.0;
    _boardView.frame = CGRectMake(6.0, 6.0, boardSz, boardSz);
    _titleLabel.frame = CGRectMake(6.0, 6.0 + boardSz + 4.0, w - 12.0, 15.0);
    _detailLabel.frame = CGRectMake(6.0, 6.0 + boardSz + 19.0, w - 12.0, 13.0);
}

@end

@interface CKRatingChartView : UIView
@property (nonatomic, strong) NSArray *points; // NSArray<NSNumber *>
@end

@implementation CKRatingChartView

- (void)setPoints:(NSArray *)points {
    _points = points;
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    BOOL light = [tm isLightSkin];
    UIColor *bg = light ? [UIColor colorWithWhite:0.0 alpha:0.06] : [UIColor colorWithWhite:0.0 alpha:0.26];
    CGContextSetFillColorWithColor(ctx, bg.CGColor);
    CGContextFillRect(ctx, rect);

    if (_points.count < 2) {
        UIFont *f = [UIFont fontWithName:@"HelveticaNeue" size:11.0] ?: [UIFont systemFontOfSize:11.0];
        [[tm secondaryTextColor] setFill];
        NSString *msg = CKL(@"Rating graph appears after 2+ rated games");
        CGSize ms = [msg sizeWithFont:f];
        [msg drawInRect:CGRectMake(8, floor((rect.size.height - ms.height) * 0.5), rect.size.width - 16, ms.height)
               withFont:f
          lineBreakMode:NSLineBreakByTruncatingTail
              alignment:NSTextAlignmentCenter];
        return;
    }

    double minV = 1e9, maxV = -1e9;
    for (NSNumber *n in _points) {
        double v = [n doubleValue];
        if (v < minV) minV = v;
        if (v > maxV) maxV = v;
    }
    if (maxV - minV < 10.0) { maxV += 20; minV -= 20; }

    CGFloat padL = 10.0, padR = 38.0, padY = 8.0;
    CGFloat w = MAX(20.0, rect.size.width - padL - padR);
    CGFloat h = MAX(10.0, rect.size.height - padY * 2);

    // Subtle horizontal guide lines
    CGContextSetStrokeColorWithColor(ctx, (light ? [UIColor colorWithWhite:0 alpha:0.08] : [UIColor colorWithWhite:1 alpha:0.08]).CGColor);
    CGContextSetLineWidth(ctx, 1.0);
    for (int g = 0; g <= 2; ++g) {
        CGFloat gy = padY + h * (g * 0.5);
        CGContextMoveToPoint(ctx, padL, gy);
        CGContextAddLineToPoint(ctx, padL + w, gy);
    }
    CGContextStrokePath(ctx);

    CGContextSetStrokeColorWithColor(ctx, [tm accentColor].CGColor);
    CGContextSetLineWidth(ctx, 2.0);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);
    for (NSInteger i = 0; i < (NSInteger)_points.count; ++i) {
        CGFloat x = padL + (w * i) / (_points.count - 1);
        double norm = ([_points[i] doubleValue] - minV) / (maxV - minV);
        CGFloat y = padY + h * (1.0 - norm);
        if (i == 0) CGContextMoveToPoint(ctx, x, y);
        else CGContextAddLineToPoint(ctx, x, y);
    }
    CGContextStrokePath(ctx);

    UIFont *af = [UIFont fontWithName:@"Menlo-Bold" size:9.0] ?: [UIFont boldSystemFontOfSize:9.0];
    [[tm secondaryTextColor] setFill];
    NSString *hi = [NSString stringWithFormat:@"%.0f", maxV];
    NSString *lo = [NSString stringWithFormat:@"%.0f", minV];
    [hi drawInRect:CGRectMake(padL + w + 4, 3, padR - 6, 12) withFont:af lineBreakMode:NSLineBreakByClipping alignment:NSTextAlignmentRight];
    [lo drawInRect:CGRectMake(padL + w + 4, rect.size.height - 14, padR - 6, 12) withFont:af lineBreakMode:NSLineBreakByClipping alignment:NSTextAlignmentRight];
}

@end

@interface CKClubVC () <UITableViewDataSource, UITableViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) CKLeatherPanel *authCard;
@property (nonatomic, strong) UILabel *authTitleLabel;
@property (nonatomic, strong) CKBrassButton *wifiLoginBtn;
@property (nonatomic, strong) UILabel *wifiStatusLabel;
@property (nonatomic, strong) CKBrassButton *oauthBtn;
@property (nonatomic, strong) CKBrassButton *pasteTokenBtn;
@property (nonatomic, strong) CKWiFiLoginServer *wifiServer;

@property (nonatomic, strong) CKLeatherPanel *profileCard;
@property (nonatomic, strong) UILabel *usernameLabel;
@property (nonatomic, strong) CKBrassButton *signOutBtn;
@property (nonatomic, strong) UILabel *ratingsLabel;
@property (nonatomic, strong) CKRatingChartView *ratingChart;
@property (nonatomic, strong) UISegmentedControl *clubSegment; // Archive | Grid | Friends
@property (nonatomic, strong) UITableView *listTable;
@property (nonatomic, strong) UICollectionView *gridCollectionView;

@property (nonatomic, strong) NSArray *gamesList;
@property (nonatomic, strong) NSArray *friendsList;
@property (nonatomic, strong) NSMutableDictionary *cachedGridPositions;
@end

@implementation CKClubVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Club");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Club");

    // Auth Card
    _authCard = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    _authTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _authTitleLabel.backgroundColor = [UIColor clearColor];
    _authTitleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:16.0];
    _authTitleLabel.textAlignment = NSTextAlignmentCenter;
    _authTitleLabel.text = CKL(@"Connect Your Lichess Account");
    [_authCard addSubview:_authTitleLabel];

    _wifiLoginBtn = [CKBrassButton buttonWithTitle:CKL(@"Sign In on a Modern Device") style:CKButtonStyleBrass];
    [_wifiLoginBtn addTarget:self action:@selector(wifiLoginTapped) forControlEvents:UIControlEventTouchUpInside];
    [_authCard addSubview:_wifiLoginBtn];

    _wifiStatusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _wifiStatusLabel.backgroundColor = [UIColor clearColor];
    _wifiStatusLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:12.0]
        ?: [UIFont fontWithName:@"CourierNewPS-BoldMT" size:12.0]
        ?: [UIFont boldSystemFontOfSize:12.0];
    _wifiStatusLabel.textAlignment = NSTextAlignmentCenter;
    _wifiStatusLabel.numberOfLines = 2;
    _wifiStatusLabel.hidden = YES;
    [_authCard addSubview:_wifiStatusLabel];

    _oauthBtn = [CKBrassButton buttonWithTitle:CKL(@"Sign in with Lichess (OAuth2)") style:CKButtonStyleWalnut];
    [_oauthBtn addTarget:self action:@selector(oauthTapped) forControlEvents:UIControlEventTouchUpInside];
    [_authCard addSubview:_oauthBtn];

    _pasteTokenBtn = [CKBrassButton buttonWithTitle:CKL(@"Paste Personal Access Token") style:CKButtonStyleWalnut];
    [_pasteTokenBtn addTarget:self action:@selector(pasteTokenTapped) forControlEvents:UIControlEventTouchUpInside];
    [_authCard addSubview:_pasteTokenBtn];
    [self.view addSubview:_authCard];

    // Profile Card
    _profileCard = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    _usernameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _usernameLabel.backgroundColor = [UIColor clearColor];
    _usernameLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:18.0];
    [_profileCard addSubview:_usernameLabel];

    _signOutBtn = [CKBrassButton buttonWithTitle:CKL(@"Sign Out") style:CKButtonStyleCrimson];
    _signOutBtn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.5];
    [_signOutBtn addTarget:self action:@selector(signOutTapped) forControlEvents:UIControlEventTouchUpInside];
    [_profileCard addSubview:_signOutBtn];

    _ratingsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _ratingsLabel.backgroundColor = [UIColor clearColor];
    _ratingsLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:11.0];
    _ratingsLabel.numberOfLines = 2;
    [_profileCard addSubview:_ratingsLabel];

    _ratingChart = [[CKRatingChartView alloc] initWithFrame:CGRectZero];
    _ratingChart.layer.cornerRadius = 4.0;
    _ratingChart.clipsToBounds = YES;
    [_profileCard addSubview:_ratingChart];
    [self.view addSubview:_profileCard];

    _clubSegment = [[UISegmentedControl alloc] initWithItems:@[CKL(@"Game Archive"), CKL(@"Board Grid"), CKL(@"Friends & Inbox")]];
    _clubSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    _clubSegment.selectedSegmentIndex = 0;
    [_clubSegment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:_clubSegment];

    _listTable = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _listTable.dataSource = self;
    _listTable.delegate = self;
    [self.view addSubview:_listTable];

    _cachedGridPositions = [NSMutableDictionary dictionary];
    UICollectionViewFlowLayout *flow = [[UICollectionViewFlowLayout alloc] init];
    flow.minimumInteritemSpacing = 10.0;
    flow.minimumLineSpacing = 10.0;
    flow.sectionInset = UIEdgeInsetsMake(10.0, 10.0, 10.0, 10.0);
    _gridCollectionView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:flow];
    _gridCollectionView.dataSource = self;
    _gridCollectionView.delegate = self;
    _gridCollectionView.hidden = YES;
    [_gridCollectionView registerClass:[CKClubBoardCell class] forCellWithReuseIdentifier:@"ClubBoardCell"];
    [self.view addSubview:_gridCollectionView];

    [self applyTheme];
    [self refreshAuthState];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:CKThemeDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshAuthState) name:CKAuthStateDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(stopWiFiLoginServerIfRunning) name:UIApplicationDidEnterBackgroundNotification object:nil];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopWiFiLoginServerIfRunning];
}

- (void)stopWiFiLoginServerIfRunning {
    if (_wifiServer && _wifiServer.isRunning) {
        [_wifiServer stop];
        _wifiStatusLabel.hidden = YES;
        [_wifiLoginBtn setTitle:CKL(@"Sign In on a Modern Device") forState:UIControlStateNormal];
        if (self.isViewLoaded) {
            [self.view setNeedsLayout];
        }
    }
}

- (void)dealloc {
    [_wifiServer stop];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [UIColor clearColor];
    _authTitleLabel.textColor = [tm primaryTextColor];
    _wifiStatusLabel.textColor = [tm accentColor];
    _usernameLabel.textColor = [tm accentColor];
    _ratingsLabel.textColor = [tm primaryTextColor];
    _clubSegment.tintColor = [tm accentDarkColor];
    _listTable.backgroundColor = [tm cardColor];
    _listTable.separatorColor = [tm cardBorderColor];
    _gridCollectionView.backgroundColor = [UIColor clearColor];
    [_ratingChart setNeedsDisplay];
    [_listTable reloadData];
    [_gridCollectionView reloadData];
}

- (void)refreshAuthState {
    BOOL signedIn = [[CKAuthManager sharedManager] isSignedIn];
    _authCard.hidden = signedIn;
    _profileCard.hidden = !signedIn;
    _clubSegment.hidden = !signedIn;
    BOOL showGrid = (signedIn && _clubSegment.selectedSegmentIndex == 1);
    _listTable.hidden = !signedIn || showGrid;
    _gridCollectionView.hidden = !showGrid;

    if (signedIn) {
        [self stopWiFiLoginServerIfRunning];
        [self loadProfileAndData];
    }
    [self.view setNeedsLayout];
}

- (void)loadProfileAndData {
    CKAuthManager *auth = [CKAuthManager sharedManager];
    NSDictionary *prof = auth.accountProfile;
    NSString *user = auth.username ?: @"";
    _usernameLabel.text = user;

    NSDictionary *perfs = prof[@"perfs"] ?: @{};
    _ratingsLabel.text = [NSString stringWithFormat:@"Rapid: %@   Blitz: %@   Classical: %@\nBullet: %@   Corr: %@   Puzzle: %@",
                          perfs[@"rapid"][@"rating"] ?: @"-",
                          perfs[@"blitz"][@"rating"] ?: @"-",
                          perfs[@"classical"][@"rating"] ?: @"-",
                          perfs[@"bullet"][@"rating"] ?: @"-",
                          perfs[@"correspondence"][@"rating"] ?: @"-",
                          perfs[@"puzzle"][@"rating"] ?: @"-"];

    _gamesList = [[CKDatabase sharedDatabase] cachedGamesForUsername:user limit:30];
    [_cachedGridPositions removeAllObjects];
    [_listTable reloadData];
    [_gridCollectionView reloadData];

    [[CKLichessAPI sharedAPI] getGamesForUser:user max:30 completion:^(NSArray *games, NSError *error) {
        if (games.count > 0) {
            [[CKDatabase sharedDatabase] saveCachedGames:games forUsername:user];
            self.gamesList = games;
            [self.cachedGridPositions removeAllObjects];
            [self.listTable reloadData];
            [self.gridCollectionView reloadData];
        }
    }];

    [[CKLichessAPI sharedAPI] getRatingHistory:user completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        if (statusCode == 200 && [jsonObject isKindOfClass:[NSArray class]]) {
            for (NSDictionary *mode in (NSArray *)jsonObject) {
                if ([mode[@"name"] isEqualToString:@"Rapid"] || [mode[@"name"] isEqualToString:@"Blitz"]) {
                    NSArray *pts = mode[@"points"];
                    NSMutableArray *vals = [NSMutableArray array];
                    for (NSArray *p in pts) {
                        if (p.count >= 4) [vals addObject:p[3]];
                    }
                    if (vals.count >= 2) {
                        self.ratingChart.points = vals;
                        break;
                    }
                }
            }
        }
    }];

    [[CKLichessAPI sharedAPI] getFollowingWithCompletion:^(NSArray *users, NSError *error) {
        if (users) {
            self.friendsList = users;
            if (self.clubSegment.selectedSegmentIndex == 2) [self.listTable reloadData];
        }
    }];
}

- (void)wifiLoginTapped {
    if (_wifiServer.isRunning) {
        [_wifiServer stop];
        _wifiStatusLabel.hidden = YES;
        [_wifiLoginBtn setTitle:CKL(@"Sign In on a Modern Device") forState:UIControlStateNormal];
        [self.view setNeedsLayout];
        return;
    }
    if (!_wifiServer) {
        _wifiServer = [[CKWiFiLoginServer alloc] init];
    }
    __weak typeof(self) weakSelf = self;
    BOOL started = [_wifiServer startWithCompletion:^(BOOL success, NSString *usernameOrError) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s.wifiStatusLabel.hidden = YES;
        [s.wifiLoginBtn setTitle:CKL(@"Sign In on a Modern Device") forState:UIControlStateNormal];
        [s.view setNeedsLayout];
    }];
    if (started && _wifiServer.serverURL.length > 0) {
        _wifiStatusLabel.text = [NSString stringWithFormat:CKL(@"Open on another device:\n%@"), _wifiServer.serverURL];
        _wifiStatusLabel.hidden = NO;
        [_wifiLoginBtn setTitle:CKL(@"Stop Local Sign-In Server") forState:UIControlStateNormal];
        [self.view setNeedsLayout];
    } else {
        [CKAlert showAlertWithTitle:CKL(@"Wi-Fi Required")
                            message:CKL(@"Connect this device to Wi-Fi to host the local sign-in page.")
                        cancelTitle:CKL(@"OK")
                       confirmTitle:nil
                         completion:nil];
    }
}

- (void)oauthTapped {
    [[CKAuthManager sharedManager] beginOAuthLogin];
}

- (void)pasteTokenTapped {
    [CKAlert showTextInputWithTitle:CKL(@"Personal Access Token")
                            message:CKL(@"Paste your lip_... token from lichess.org:")
                        placeholder:@"lip_..."
                        cancelTitle:CKL(@"Cancel")
                       confirmTitle:CKL(@"Sign In")
                         completion:^(BOOL confirmed, NSString *text) {
        if (confirmed && text.length > 0) {
            [[CKAuthManager sharedManager] signInWithPersonalToken:text completion:^(BOOL success, NSString *errorMessage) {
                if (!success) {
                    [CKAlert showAlertWithTitle:CKL(@"Sign In Failed") message:errorMessage ?: CKL(@"Invalid token") cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
                }
            }];
        }
    }];
}

- (void)signOutTapped {
    NSString *user = [[CKAuthManager sharedManager] username] ?: CKL(@"your account");
    [CKAlert showAlertWithTitle:CKL(@"Sign Out")
                        message:[NSString stringWithFormat:CKL(@"Are you sure you want to sign out of %@?"), user]
                    cancelTitle:CKL(@"Cancel")
                   confirmTitle:CKL(@"Sign Out")
                     completion:^(BOOL confirmed) {
        if (confirmed) {
            [[CKAuthManager sharedManager] signOut];
        }
    }];
}

- (void)segmentChanged {
    BOOL showGrid = (_clubSegment.selectedSegmentIndex == 1);
    _listTable.hidden = showGrid;
    _gridCollectionView.hidden = !showGrid;
    if (showGrid) {
        [_gridCollectionView reloadData];
    } else {
        [_listTable reloadData];
    }
}

- (void)openGameInAnalysis:(NSDictionary *)g {
    NSString *pgn = g[@"pgn"];
    if (pgn.length > 0) {
        [[CKRootContainerVC sharedRoot] presentAnalysisWithPGN:pgn];
    }
}

- (CKChessPosition *)positionForGameAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)_gamesList.count) return [[CKChessPosition alloc] init];
    CKChessPosition *cached = _cachedGridPositions[@(index)];
    if (cached) return cached;

    NSDictionary *g = _gamesList[index];
    BOOL is960 = [g[@"variant"] isEqualToString:@"chess960"];
    CKChessPosition *pos = nil;
    NSString *lastFen = g[@"lastFen"];
    if ([lastFen isKindOfClass:[NSString class]] && lastFen.length > 0) {
        pos = [[CKChessPosition alloc] initWithFEN:lastFen chess960:is960];
    } else if ([g[@"pgn"] isKindOfClass:[NSString class]] && [g[@"pgn"] length] > 0) {
        CKPGNParseResult *res = [CKChessPosition parsePGN:g[@"pgn"]];
        if (res) {
            pos = [[CKChessPosition alloc] initWithFEN:res.initialFEN chess960:res.isChess960];
            CKPGNMoveNode *n = res.rootNode.children.count > 0 ? res.rootNode.children[0] : nil;
            while (n) {
                [pos makeUCIMove:n.uci];
                n = n.children.count > 0 ? n.children[0] : nil;
            }
        }
    }
    if (!pos) pos = [[CKChessPosition alloc] init];
    _cachedGridPositions[@(index)] = pos;
    return pos;
}

#pragma mark - CollectionView (Board Grid)

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return _gamesList.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = collectionView.bounds.size.width;
    NSInteger cols = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? (w > 700.0 ? 4 : 3) : 2;
    CGFloat gap = 10.0;
    CGFloat itemW = floor((w - gap * (cols + 1)) / cols);
    return CGSizeMake(itemW, itemW + 34.0);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    CKClubBoardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"ClubBoardCell" forIndexPath:indexPath];
    CKThemeManager *tm = [CKThemeManager sharedManager];
    cell.contentView.backgroundColor = [tm cardColor];
    cell.contentView.layer.borderColor = [tm cardBorderColor].CGColor;
    cell.titleLabel.textColor = [tm primaryTextColor];
    cell.detailLabel.textColor = [tm secondaryTextColor];

    NSDictionary *g = _gamesList[indexPath.item];
    NSString *w = g[@"players"][@"white"][@"user"][@"name"] ?: @"White";
    NSString *b = g[@"players"][@"black"][@"user"][@"name"] ?: @"Black";
    NSString *opening = g[@"opening"][@"name"] ?: (g[@"speed"] ?: @"Game");
    cell.titleLabel.text = [NSString stringWithFormat:@"%@ vs %@", w, b];
    cell.detailLabel.text = [NSString stringWithFormat:@"%@ • %@", g[@"status"] ?: @"", opening];

    NSString *myUser = [[[CKAuthManager sharedManager] username] lowercaseString];
    NSString *bId = [g[@"players"][@"black"][@"user"][@"id"] lowercaseString];
    cell.boardView.flipped = (myUser.length > 0 && [bId isEqualToString:myUser]);
    cell.boardView.position = [self positionForGameAtIndex:indexPath.item];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.item >= 0 && indexPath.item < (NSInteger)_gamesList.count) {
        [self openGameInAnalysis:_gamesList[indexPath.item]];
    }
}

#pragma mark - TableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (_clubSegment.selectedSegmentIndex == 0) ? _gamesList.count : _friendsList.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ClubCell"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"ClubCell"];
    CKThemeManager *tm = [CKThemeManager sharedManager];
    cell.backgroundColor = [tm cardColor];
    cell.textLabel.textColor = [tm primaryTextColor];
    cell.detailTextLabel.textColor = [tm secondaryTextColor];

    if (_clubSegment.selectedSegmentIndex == 0) {
        NSDictionary *g = _gamesList[indexPath.row];
        NSString *w = g[@"players"][@"white"][@"user"][@"name"] ?: @"White";
        NSString *b = g[@"players"][@"black"][@"user"][@"name"] ?: @"Black";
        NSString *opening = g[@"opening"][@"name"] ?: (g[@"speed"] ?: @"Game");
        cell.textLabel.text = [NSString stringWithFormat:@"%@ vs %@", w, b];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ • %@", g[@"status"] ?: @"", opening];
    } else {
        NSDictionary *u = _friendsList[indexPath.row];
        cell.textLabel.text = u[@"username"] ?: u[@"id"] ?: @"Friend";
        cell.detailTextLabel.text = CKL(@"Tap to Challenge or Message");
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (_clubSegment.selectedSegmentIndex == 0) {
        [self openGameInAnalysis:_gamesList[indexPath.row]];
    } else {
        NSDictionary *u = _friendsList[indexPath.row];
        NSString *uname = u[@"username"] ?: u[@"id"];
        if (!uname) return;
        [CKAlert showActionSheetWithTitle:uname inView:self.view cancelTitle:CKL(@"Cancel") destructiveTitle:nil otherTitles:@[CKL(@"Challenge (5+0 Blitz)")] completion:^(NSInteger idx, BOOL isCancel, BOOL isDest) {
            if (isCancel) return;
            if (idx == 0) {
                [[CKLichessAPI sharedAPI] challengeUser:uname rated:YES timeSec:300 increment:0 days:0 color:@"random" variant:@"standard" completion:nil];
            }
        }];
    }
}

#pragma mark - Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    CGFloat navH = 0.0;

    CGFloat cw = MIN(520.0, sz.width - 24);
    CGFloat cx = (sz.width - cw) * 0.5;
    BOOL showWifi = !_wifiStatusLabel.hidden;
    CGFloat wifiExtra = showWifi ? 44.0 : 0.0;
    _authCard.frame = CGRectMake(cx, navH + 20, cw, 224.0 + wifiExtra);
    _authTitleLabel.frame = CGRectMake(14, 14, cw - 28, 24);
    _wifiLoginBtn.frame = CGRectMake(14, 48, cw - 28, 42);
    _wifiStatusLabel.frame = CGRectMake(14, 94, cw - 28, 38);
    CGFloat nextY = 100.0 + wifiExtra;
    _oauthBtn.frame = CGRectMake(14, nextY, cw - 28, 40);
    _pasteTokenBtn.frame = CGRectMake(14, nextY + 50, cw - 28, 40);

    CGFloat profW = sz.width - 24;
    _profileCard.frame = CGRectMake(12, navH + 12, profW, 154);
    _signOutBtn.frame = CGRectMake(profW - 104, 12, 92, 32);
    _usernameLabel.frame = CGRectMake(12, 13, profW - 124, 28);
    _ratingsLabel.frame = CGRectMake(12, 48, profW - 24, 32);
    _ratingChart.frame = CGRectMake(12, 84, profW - 24, 60);

    _clubSegment.frame = CGRectMake(12, navH + 172, sz.width - 24, 30);
    CGRect contentFrame = CGRectMake(0, navH + 208, sz.width, sz.height - (navH + 208));
    _listTable.frame = contentFrame;
    _gridCollectionView.frame = contentFrame;
}

@end
