#import "CKAtelierVC.h"
#import <QuartzCore/QuartzCore.h>
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKDatabase.h"
#import "CKSoundManager.h"

@interface CKAttributionsVC : UIViewController
@end

@implementation CKAttributionsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Open-Source Attributions");

    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [tm backgroundColor];

    NSString *path = [[NSBundle mainBundle] pathForResource:@"ATTRIBUTIONS" ofType:@"md"];
    NSString *text = path ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] : nil;
    if (!text.length) {
        text = @"ATTRIBUTIONS.md could not be loaded from the application bundle.";
    }

    UITextView *tv = [[UITextView alloc] initWithFrame:self.view.bounds];
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tv.backgroundColor = [tm backgroundColor];
    tv.textColor = [tm primaryTextColor];
    tv.font = [UIFont fontWithName:@"Menlo" size:12.0] ?: [UIFont systemFontOfSize:13.0];
    tv.editable = NO;
    tv.alwaysBounceVertical = YES;
    tv.dataDetectorTypes = UIDataDetectorTypeLink;
    tv.text = text;
    [self.view addSubview:tv];
}

- (void)dismissModal:(id)sender {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

typedef NS_ENUM(NSInteger, CKOptionPickerKind) {
    CKOptionPickerPlain = 0,
    CKOptionPickerBoard = 1,
    CKOptionPickerPieces = 2
};

@interface CKPreviewPickerCell : UITableViewCell
@property (nonatomic, strong) UIImageView *previewStripView;
@end

@implementation CKPreviewPickerCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        _previewStripView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _previewStripView.contentMode = UIViewContentModeScaleAspectFit;
        [self.contentView addSubview:_previewStripView];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat cw = self.contentView.bounds.size.width;
    CGFloat ch = self.contentView.bounds.size.height;
    CGFloat stripW = (cw < 300.0) ? 120.0 : 156.0;
    CGFloat stripH = floor(stripW / 6.0);
    CGFloat sx = MAX(100.0, cw - stripW - 8.0);
    _previewStripView.frame = CGRectMake(sx, floor((ch - stripH) * 0.5), stripW, stripH);

    CGRect tf = self.textLabel.frame;
    CGFloat maxTitleW = MAX(60.0, sx - tf.origin.x - 8.0);
    if (tf.size.width > maxTitleW) {
        tf.size.width = maxTitleW;
        self.textLabel.frame = tf;
    }
}

@end

@interface CKOptionPickerVC : UITableViewController
@property (nonatomic, copy) NSArray *options;
@property (nonatomic, copy) NSArray *optionIds;
@property (nonatomic, assign) CKOptionPickerKind pickerKind;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, strong) NSCache *previewCache;
@property (nonatomic, copy) void (^onSelect)(NSInteger idx);
@end

@implementation CKOptionPickerVC

- (instancetype)initWithTitle:(NSString *)title
                      options:(NSArray *)options
                    optionIds:(NSArray *)optionIds
                   pickerKind:(CKOptionPickerKind)kind
                selectedIndex:(NSInteger)selectedIndex
                     onSelect:(void (^)(NSInteger idx))onSelect {
    self = [super initWithStyle:UITableViewStyleGrouped];
    if (self) {
        self.title = title;
        _options = [options copy];
        _optionIds = [optionIds copy];
        _pickerKind = kind;
        _selectedIndex = selectedIndex;
        _previewCache = [[NSCache alloc] init];
        _onSelect = [onSelect copy];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.backgroundView = nil;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    [self applyTheme];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [tm backgroundColor];
    self.tableView.backgroundColor = [tm backgroundColor];
    self.tableView.separatorColor = [tm separatorColor];
    [self.tableView reloadData];
}

- (UIImage *)previewStripForRow:(NSInteger)row {
    if (_pickerKind == CKOptionPickerPlain || row < 0 || row >= (NSInteger)_optionIds.count) return nil;
    CKThemeManager *tm = [CKThemeManager sharedManager];
    NSString *optId = _optionIds[row];
    NSString *key = (_pickerKind == CKOptionPickerBoard)
        ? [NSString stringWithFormat:@"b_%@", optId]
        : [NSString stringWithFormat:@"p_%@_%@", optId, tm.boardName ?: @"wood2"];
    UIImage *cached = [_previewCache objectForKey:key];
    if (cached) return cached;

    CGFloat sq = 26.0;
    CGSize sz = CGSizeMake(sq * 6.0, sq);
    UIGraphicsBeginImageContextWithOptions(sz, YES, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    UIImage *boardImg = (_pickerKind == CKOptionPickerBoard)
        ? [tm boardImageForName:optId]
        : [tm boardImage];

    if (boardImg) {
        // Draw the top 6 squares of the 8x8 board texture (scaled so 8 squares = sq * 8)
        [boardImg drawInRect:CGRectMake(0, 0, sq * 8.0, sq * 8.0)];
    } else {
        for (NSInteger i = 0; i < 6; ++i) {
            UIColor *c = (i % 2 == 0)
                ? [UIColor colorWithRed:0xF0/255.0 green:0xD9/255.0 blue:0xB5/255.0 alpha:1.0]
                : [UIColor colorWithRed:0xB5/255.0 green:0x88/255.0 blue:0x63/255.0 alpha:1.0];
            [c setFill];
            CGContextFillRect(ctx, CGRectMake(i * sq, 0, sq, sq));
        }
    }

    if (_pickerKind == CKOptionPickerPieces && ![optId isEqualToString:@"blindfold"]) {
        NSArray *codes = @[@"wK", @"wQ", @"wR", @"wB", @"wN", @"wP"];
        for (NSInteger i = 0; i < 6; ++i) {
            UIImage *pImg = [tm pieceImageForCode:codes[i] set:optId];
            if (pImg) {
                [pImg drawInRect:CGRectMake(i * sq + 1.5, 1.5, sq - 3.0, sq - 3.0)];
            }
        }
    }

    [[UIColor colorWithWhite:0.0 alpha:0.35] setStroke];
    CGContextSetLineWidth(ctx, 1.0);
    CGContextStrokeRect(ctx, CGRectMake(0.5, 0.5, sz.width - 1.0, sz.height - 1.0));

    UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    if (out) [_previewCache setObject:out forKey:key];
    return out;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_options.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return (_pickerKind == CKOptionPickerPlain) ? 44.0 : 48.0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *reuseId = (_pickerKind == CKOptionPickerPlain) ? @"OptionPickerCell" : @"OptionPreviewCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseId];
    if (!cell) {
        if (_pickerKind != CKOptionPickerPlain) {
            cell = [[CKPreviewPickerCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseId];
        } else {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseId];
        }
        cell.textLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:15.0];
        cell.textLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        cell.selectedBackgroundView = [[UIView alloc] initWithFrame:CGRectZero];
    }
    CKThemeManager *tm = [CKThemeManager sharedManager];
    cell.backgroundColor = [tm cardColor];
    cell.textLabel.textColor = (indexPath.row == _selectedIndex) ? [tm accentColor] : [tm primaryTextColor];
    cell.selectedBackgroundView.backgroundColor = [tm selectedCellBackgroundColor];
    cell.textLabel.text = _options[indexPath.row];
    cell.accessoryType = (indexPath.row == _selectedIndex) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;

    if (_pickerKind != CKOptionPickerPlain && [cell isKindOfClass:[CKPreviewPickerCell class]]) {
        ((CKPreviewPickerCell *)cell).previewStripView.image = [self previewStripForRow:indexPath.row];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    _selectedIndex = indexPath.row;
    if (_onSelect) {
        _onSelect(indexPath.row);
    }
    [tableView reloadData];
    [self.navigationController popViewControllerAnimated:YES];
}

@end

@interface CKAtelierVC () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UIImageView *previewBoardView;
@property (nonatomic, copy) NSString *renderedPreviewKey;
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation CKAtelierVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Settings");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Settings");

    _previewBoardView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _previewBoardView.contentMode = UIViewContentModeScaleAspectFit;
    _previewBoardView.layer.borderWidth = 2.0;
    [self.view addSubview:_previewBoardView];

    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.backgroundView = nil;
    _tableView.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    [self.view addSubview:_tableView];

    [self applyTheme];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UIImage *)renderStaticBoardPreview {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    CGFloat dim = 280.0;
    CGFloat sq = dim / 8.0;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(dim, dim), YES, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    UIImage *boardImg = [tm boardImage];
    if (boardImg) {
        [boardImg drawInRect:CGRectMake(0, 0, dim, dim)];
    } else {
        for (NSInteger r = 0; r < 8; ++r) {
            for (NSInteger f = 0; f < 8; ++f) {
                BOOL lightSq = ((r + f) % 2 == 0);
                UIColor *c = lightSq
                    ? [UIColor colorWithRed:0xF0/255.0 green:0xD9/255.0 blue:0xB5/255.0 alpha:1.0]
                    : [UIColor colorWithRed:0xB5/255.0 green:0x88/255.0 blue:0x63/255.0 alpha:1.0];
                [c setFill];
                CGContextFillRect(ctx, CGRectMake(f * sq, r * sq, sq, sq));
            }
        }
    }

    // Optional last-move highlight (f1 -> c4)
    if (tm.showLastMove) {
        [[UIColor colorWithRed:0.86 green:0.78 blue:0.20 alpha:0.42] setFill];
        CGContextFillRect(ctx, CGRectMake(5 * sq, 7 * sq, sq, sq)); // f1
        CGContextFillRect(ctx, CGRectMake(2 * sq, 4 * sq, sq, sq)); // c4
    }

    // Static Italian Game piece layout: rank 8..1 top to bottom
    static const char *kRows[8] = {
        "r.bqk..r",
        "pppp.ppp",
        "..n..n..",
        "..b.p...",
        "..B.P...",
        ".....N..",
        "PPPP.PPP",
        "RNBQK..R"
    };
    for (NSInteger row = 0; row < 8; ++row) {
        for (NSInteger col = 0; col < 8; ++col) {
            char ch = kRows[row][col];
            if (ch == '.') continue;
            NSString *code = nil;
            switch (ch) {
                case 'P': code = @"wP"; break; case 'N': code = @"wN"; break;
                case 'B': code = @"wB"; break; case 'R': code = @"wR"; break;
                case 'Q': code = @"wQ"; break; case 'K': code = @"wK"; break;
                case 'p': code = @"bP"; break; case 'n': code = @"bN"; break;
                case 'b': code = @"bB"; break; case 'r': code = @"bR"; break;
                case 'q': code = @"bQ"; break; case 'k': code = @"bK"; break;
            }
            UIImage *pImg = code ? [tm pieceImageForCode:code] : nil;
            if (pImg) {
                [pImg drawInRect:CGRectMake(col * sq + 1.0, row * sq + 1.0, sq - 2.0, sq - 2.0)];
            }
        }
    }

    // Optional legal-move dots for Nf3 (g5, e5, d4, g1)
    if (tm.showLegalMoves) {
        static const NSInteger dots[4][2] = {{6, 3}, {4, 3}, {3, 4}, {6, 7}};
        [[UIColor colorWithRed:0.12 green:0.42 blue:0.20 alpha:0.55] setFill];
        for (NSInteger i = 0; i < 4; ++i) {
            CGFloat cx = (dots[i][0] + 0.5) * sq;
            CGFloat cy = (dots[i][1] + 0.5) * sq;
            CGFloat rad = sq * 0.16;
            CGContextFillEllipseInRect(ctx, CGRectMake(cx - rad, cy - rad, rad * 2.0, rad * 2.0));
        }
    }

    // Optional inside coordinates
    if (tm.coordinateMode != CKCoordOff) {
        UIFont *cf = [UIFont fontWithName:@"HelveticaNeue-Bold" size:8.5] ?: [UIFont boldSystemFontOfSize:8.5];
        for (NSInteger i = 0; i < 8; ++i) {
            BOOL darkRank = (i % 2 == 1);
            [(darkRank ? [UIColor colorWithWhite:1.0 alpha:0.78] : [UIColor colorWithWhite:0.0 alpha:0.55]) setFill];
            NSString *rankStr = [NSString stringWithFormat:@"%ld", (long)(8 - i)];
            [rankStr drawAtPoint:CGPointMake(2.0, i * sq + 1.0) withFont:cf];

            BOOL darkFile = (i % 2 == 0);
            [(darkFile ? [UIColor colorWithWhite:1.0 alpha:0.78] : [UIColor colorWithWhite:0.0 alpha:0.55]) setFill];
            NSString *fileStr = [NSString stringWithFormat:@"%c", (char)('a' + i)];
            [fileStr drawAtPoint:CGPointMake((i + 1) * sq - 7.5, dim - 10.5) withFont:cf];
        }
    }

    UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return out;
}

- (void)refreshLivePreview {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    NSString *key = [NSString stringWithFormat:@"%@|%@|%d|%d|%ld",
                     tm.boardName ?: @"", tm.pieceSet ?: @"",
                     tm.showLastMove ? 1 : 0, tm.showLegalMoves ? 1 : 0, (long)tm.coordinateMode];
    if (![_renderedPreviewKey isEqualToString:key]) {
        _renderedPreviewKey = key;
        _previewBoardView.image = [self renderStaticBoardPreview];
    }
    _previewBoardView.layer.borderColor = [tm cardBorderColor].CGColor;
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    self.view.backgroundColor = [UIColor clearColor];
    _tableView.backgroundColor = [UIColor clearColor];
    _tableView.separatorColor = [tm separatorColor];
    [self refreshLivePreview];
    [_tableView reloadData];
    [self.view setNeedsLayout];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
    BOOL isLandscape = (sz.width > sz.height);

    if (isLandscape) {
        CGFloat boardSz = MIN(isPad ? 420.0 : 250.0, sz.height - 28.0);
        CGFloat by = floor((sz.height - boardSz) * 0.5);
        _previewBoardView.frame = CGRectMake(16, by, boardSz, boardSz);
        _tableView.frame = CGRectMake(boardSz + 28, 0, sz.width - boardSz - 28, sz.height);
    } else {
        CGFloat boardSz = MIN(isPad ? 420.0 : 196.0, sz.width - 40);
        _previewBoardView.frame = CGRectMake(floor((sz.width - boardSz) * 0.5), 12, boardSz, boardSz);
        CGFloat tableY = boardSz + 20;
        _tableView.frame = CGRectMake(0, tableY, sz.width, sz.height - tableY);
    }
}

#pragma mark - TableView

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 32.0;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 32.0)];
    v.backgroundColor = [UIColor clearColor];

    CGFloat leftInset = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? 52.0 : 24.0;
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(leftInset, 6, MAX(0, tableView.bounds.size.width - leftInset - 16), 22)];
    lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    lbl.backgroundColor = [UIColor clearColor];
    lbl.font = [UIFont fontWithName:@"Georgia-Bold" size:14.0];
    lbl.textColor = [tm sectionHeaderTextColor];
    lbl.shadowColor = [tm isLightSkin] ? [UIColor colorWithWhite:1.0 alpha:0.6] : [UIColor colorWithWhite:0.0 alpha:0.65];
    lbl.shadowOffset = CGSizeMake(0, [tm isLightSkin] ? 1 : -1);
    if (section == 0) lbl.text = CKL(@"Appearance");
    else if (section == 1) lbl.text = CKL(@"Board & Gameplay");
    else lbl.text = CKL(@"Storage & Licenses");
    [v addSubview:lbl];
    return v;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 4;
    if (section == 1) return 10;
    return 2;
}

- (UILabel *)bronzeChevron {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    UILabel *chev = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 14, 20)];
    chev.backgroundColor = [UIColor clearColor];
    chev.text = @"›";
    chev.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:20.0];
    chev.textColor = [tm accentColor];
    chev.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.7];
    chev.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    chev.textAlignment = NSTextAlignmentRight;
    return chev;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    BOOL isSwitchRow = (indexPath.section == 1 && indexPath.row < 7);
    NSString *reuseId = isSwitchRow ? @"SettingSwitchCell" : @"SettingValueCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseId];
    CKThemeManager *tm = [CKThemeManager sharedManager];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:reuseId];
        cell.textLabel.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:15.0];
        cell.detailTextLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:14.0];
        UIView *selBg = [[UIView alloc] initWithFrame:CGRectZero];
        cell.selectedBackgroundView = selBg;
        if (isSwitchRow) {
            UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectZero];
            [sw addTarget:self action:@selector(switchToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        } else {
            cell.accessoryView = [self bronzeChevron];
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
        }
    }

    cell.backgroundColor = [tm cardColor];
    cell.textLabel.textColor = [tm primaryTextColor];
    cell.detailTextLabel.textColor = [tm accentColor];
    cell.selectedBackgroundView.backgroundColor = [tm selectedCellBackgroundColor];
    if (!isSwitchRow && [cell.accessoryView isKindOfClass:[UILabel class]]) {
        UILabel *chev = (UILabel *)cell.accessoryView;
        BOOL light = [tm isLightSkin];
        chev.textColor = [tm accentColor];
        chev.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.7];
        chev.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    }

    if (indexPath.section == 0) {
        if (indexPath.row == 0) {
            cell.textLabel.text = CKL(@"App Skin");
            NSArray *skins = [CKThemeManager allSkinNames];
            NSUInteger sIdx = (tm.skin >= 0 && (NSUInteger)tm.skin < skins.count) ? (NSUInteger)tm.skin : 0;
            cell.detailTextLabel.text = skins[sIdx];
        } else if (indexPath.row == 1) {
            cell.textLabel.text = CKL(@"Board Texture");
            cell.detailTextLabel.text = [CKThemeManager displayNameForBoard:tm.boardName];
        } else if (indexPath.row == 2) {
            cell.textLabel.text = CKL(@"Piece Set");
            cell.detailTextLabel.text = [CKThemeManager displayNameForPieceSet:tm.pieceSet];
        } else {
            cell.textLabel.text = CKL(@"Sound Pack");
            cell.detailTextLabel.text = [CKThemeManager displayNameForSoundPack:tm.soundPack];
        }
    } else if (indexPath.section == 1) {
        NSArray *titles = @[
            CKL(@"Auto-Queen Promotion"),
            CKL(@"Show Legal Moves"),
            CKL(@"Highlight Last Move"),
            CKL(@"Highlight Check"),
            CKL(@"Show Material Delta"),
            CKL(@"Enable Client Premoves"),
            CKL(@"Left-Handed iPad Layout"),
            CKL(@"Coordinates"),
            CKL(@"Move Input"),
            CKL(@"Animation Speed")
        ];
        cell.textLabel.text = titles[indexPath.row];
        if (isSwitchRow) {
            cell.detailTextLabel.text = nil;
            UISwitch *sw = (UISwitch *)cell.accessoryView;
            sw.tag = indexPath.row;
            BOOL vals[] = {tm.autoQueen, tm.showLegalMoves, tm.showLastMove, tm.highlightCheck, tm.showMaterial, tm.enablePremoves, tm.leftHandedIPad};
            sw.on = vals[indexPath.row];
        } else if (indexPath.row == 7) {
            NSArray *cNames = @[CKL(@"Inside"), CKL(@"Outside"), CKL(@"Off")];
            cell.detailTextLabel.text = cNames[tm.coordinateMode];
        } else if (indexPath.row == 8) {
            NSArray *mNames = @[CKL(@"Drag & Tap"), CKL(@"Drag Only"), CKL(@"Tap Only")];
            cell.detailTextLabel.text = mNames[tm.moveInputMode];
        } else {
            double d = tm.animationDuration;
            NSString *spd = (d <= 0.01) ? CKL(@"Off") : (d <= 0.15 ? CKL(@"Fast") : (d <= 0.28 ? CKL(@"Normal") : CKL(@"Slow")));
            cell.detailTextLabel.text = spd;
        }
    } else {
        if (indexPath.row == 0) {
            cell.textLabel.text = CKL(@"Clear Offline Cache");
            cell.detailTextLabel.text = @"SQLite";
        } else {
            cell.textLabel.text = CKL(@"Open-Source Attributions");
            cell.detailTextLabel.text = @"GPLv3 / AGPLv3 / CC";
        }
    }
    return cell;
}

- (void)switchToggled:(UISwitch *)sw {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    switch (sw.tag) {
        case 0: tm.autoQueen = sw.on; break;
        case 1: tm.showLegalMoves = sw.on; break;
        case 2: tm.showLastMove = sw.on; break;
        case 3: tm.highlightCheck = sw.on; break;
        case 4: tm.showMaterial = sw.on; break;
        case 5: tm.enablePremoves = sw.on; break;
        case 6: tm.leftHandedIPad = sw.on; break;
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    CKThemeManager *tm = [CKThemeManager sharedManager];

    if (indexPath.section == 0) {
        CKOptionPickerVC *picker = nil;
        if (indexPath.row == 0) {
            NSArray *skins = [CKThemeManager allSkinNames];
            picker = [[CKOptionPickerVC alloc] initWithTitle:CKL(@"App Skin")
                                                     options:skins
                                                   optionIds:nil
                                                  pickerKind:CKOptionPickerPlain
                                               selectedIndex:(NSInteger)tm.skin
                                                    onSelect:^(NSInteger idx) {
                tm.skin = (CKSkinType)idx;
            }];
        } else if (indexPath.row == 1) {
            NSArray *ids = [CKThemeManager allBoardIds];
            NSInteger cur = (NSInteger)[ids indexOfObject:tm.boardName];
            if (cur == NSNotFound) cur = 0;
            picker = [[CKOptionPickerVC alloc] initWithTitle:CKL(@"Board Texture")
                                                     options:[CKThemeManager allBoardDisplayNames]
                                                   optionIds:ids
                                                  pickerKind:CKOptionPickerBoard
                                               selectedIndex:cur
                                                    onSelect:^(NSInteger idx) {
                tm.boardName = ids[idx];
            }];
        } else if (indexPath.row == 2) {
            NSArray *sets = [CKThemeManager allPieceSets];
            NSInteger cur = (NSInteger)[sets indexOfObject:tm.pieceSet];
            if (cur == NSNotFound) cur = 0;
            picker = [[CKOptionPickerVC alloc] initWithTitle:CKL(@"Piece Set")
                                                     options:[CKThemeManager allPieceSetDisplayNames]
                                                   optionIds:sets
                                                  pickerKind:CKOptionPickerPieces
                                               selectedIndex:cur
                                                    onSelect:^(NSInteger idx) {
                tm.pieceSet = sets[idx];
            }];
        } else {
            NSArray *packs = [CKThemeManager allSoundPacks];
            NSInteger cur = (NSInteger)[packs indexOfObject:tm.soundPack];
            if (cur == NSNotFound) cur = 0;
            picker = [[CKOptionPickerVC alloc] initWithTitle:CKL(@"Sound Pack")
                                                     options:[CKThemeManager allSoundPackDisplayNames]
                                                   optionIds:packs
                                                  pickerKind:CKOptionPickerPlain
                                               selectedIndex:cur
                                                    onSelect:^(NSInteger idx) {
                tm.soundPack = packs[idx];
                [[CKSoundManager sharedManager] playSound:CKSoundMove];
            }];
        }
        if (picker && self.navigationController) {
            [self.navigationController pushViewController:picker animated:YES];
        }
    } else if (indexPath.section == 1) {
        if (indexPath.row == 7) {
            tm.coordinateMode = (CKCoordMode)((tm.coordinateMode + 1) % 3);
        } else if (indexPath.row == 8) {
            tm.moveInputMode = (CKMoveInputMode)((tm.moveInputMode + 1) % 3);
        } else if (indexPath.row == 9) {
            double d = tm.animationDuration;
            if (d <= 0.01) tm.animationDuration = 0.12;
            else if (d <= 0.15) tm.animationDuration = 0.22;
            else if (d <= 0.28) tm.animationDuration = 0.38;
            else tm.animationDuration = 0.0;
        }
    } else if (indexPath.section == 2) {
        if (indexPath.row == 0) {
            [[CKDatabase sharedDatabase] clearAllCaches];
            [CKAlert showAlertWithTitle:CKL(@"Cache Cleared") message:CKL(@"Offline puzzle and game caches have been cleared.") cancelTitle:CKL(@"OK") confirmTitle:nil completion:nil];
        } else {
            CKAttributionsVC *vc = [[CKAttributionsVC alloc] init];
            if (self.navigationController) {
                [self.navigationController pushViewController:vc animated:YES];
            } else {
                UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
                vc.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:vc action:@selector(dismissModal:)];
                [self presentViewController:nav animated:YES completion:nil];
            }
        }
    }
}

@end
