#import "CKBoardView.h"
#import "CKThemeManager.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>

@interface CKBoardView () {
    CALayer *_pieceLayers[64];
    NSString *_squarePieces[64];
    CALayer *_highlightLayers[64];
    CALayer *_legalDotLayers[64];
    NSInteger _selectedSquare;
    NSInteger _draggingSquare;
    CGPoint _dragStartPoint;
    BOOL _isDragging;
    NSInteger _arrowStartSquare;
    NSInteger _pendingPromoFrom;
    NSInteger _pendingPromoTo;
    BOOL _pendingPromoIsPremove;
    BOOL _coordinatesDirty;
    CGSize _lastLayoutSize;
}
@property (nonatomic, strong) UIView *frameBevelView;
@property (nonatomic, strong) CALayer *frameTopHighlight;
@property (nonatomic, strong) CALayer *boardInnerLip;
@property (nonatomic, strong) UIImageView *boardImageView;
@property (nonatomic, strong) CALayer *highlightsContainer;
@property (nonatomic, strong) CALayer *piecesContainer;
@property (nonatomic, strong) CALayer *legalDotsContainer;
@property (nonatomic, strong) CKAnnotationLayer *annotationLayer;
@property (nonatomic, strong) UIView *coordContainer;
@property (nonatomic, strong) NSMutableArray *coordLabels;
@property (nonatomic, strong) UIView *promoPopover;
@property (nonatomic, strong) UILabel *moveBadgeLabel;
@property (nonatomic, strong) UILabel *toastLabel;
@property (nonatomic, strong) NSMutableArray *positionHistory;
@property (nonatomic, strong) NSMutableArray *userAnnotations;
@property (nonatomic, strong) NSArray *legalTargetsForSelected;
@end

@implementation CKBoardView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _selectedSquare = -1;
        _draggingSquare = -1;
        _arrowStartSquare = -1;
        _lastMoveFrom = -1;
        _lastMoveTo = -1;
        _premoveFrom = -1;
        _premoveTo = -1;
        _allowedColor = -1;
        _interactive = YES;
        _coordinatesDirty = YES;
        _lastLayoutSize = CGSizeZero;
        _positionHistory = [NSMutableArray array];
        _userAnnotations = [NSMutableArray array];
        _coordLabels = [NSMutableArray array];

        self.backgroundColor = [UIColor clearColor];

        _frameBevelView = [[UIView alloc] initWithFrame:CGRectZero];
        _frameBevelView.layer.cornerRadius = 6.0;
        _frameBevelView.layer.shadowColor = [UIColor blackColor].CGColor;
        _frameBevelView.layer.shadowOffset = CGSizeMake(0, 3.5);
        _frameBevelView.layer.shadowRadius = 7.0;
        _frameBevelView.layer.shadowOpacity = 0.52;
        [self addSubview:_frameBevelView];

        _frameTopHighlight = [CALayer layer];
        _frameTopHighlight.backgroundColor = [UIColor colorWithRed:1.0 green:0.94 blue:0.84 alpha:0.16].CGColor;
        [_frameBevelView.layer addSublayer:_frameTopHighlight];

        _boardInnerLip = [CALayer layer];
        _boardInnerLip.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
        [_frameBevelView.layer addSublayer:_boardInnerLip];

        _boardImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _boardImageView.userInteractionEnabled = NO;
        _boardImageView.clipsToBounds = YES;
        [_frameBevelView addSubview:_boardImageView];

        _highlightsContainer = [CALayer layer];
        [_boardImageView.layer addSublayer:_highlightsContainer];

        _piecesContainer = [CALayer layer];
        [_boardImageView.layer addSublayer:_piecesContainer];

        _legalDotsContainer = [CALayer layer];
        [_boardImageView.layer addSublayer:_legalDotsContainer];

        _annotationLayer = [[CKAnnotationLayer alloc] init];
        [_boardImageView.layer addSublayer:_annotationLayer];

        _coordContainer = [[UIView alloc] initWithFrame:CGRectZero];
        _coordContainer.userInteractionEnabled = NO;
        [_frameBevelView addSubview:_coordContainer];

        _moveBadgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _moveBadgeLabel.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.65];
        _moveBadgeLabel.textColor = [UIColor colorWithRed:0xF5/255.0 green:0xED/255.0 blue:0xE0/255.0 alpha:1.0];
        _moveBadgeLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:10.0]
            ?: [UIFont fontWithName:@"CourierNewPS-BoldMT" size:10.0]
            ?: [UIFont boldSystemFontOfSize:10.0];
        _moveBadgeLabel.textAlignment = NSTextAlignmentCenter;
        _moveBadgeLabel.layer.cornerRadius = 4.0;
        _moveBadgeLabel.clipsToBounds = YES;
        _moveBadgeLabel.hidden = YES;
        [_frameBevelView addSubview:_moveBadgeLabel];

        _toastLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _toastLabel.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.84];
        _toastLabel.textColor = [UIColor colorWithRed:0xF5/255.0 green:0xED/255.0 blue:0xE0/255.0 alpha:1.0];
        _toastLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.0];
        _toastLabel.textAlignment = NSTextAlignmentCenter;
        _toastLabel.layer.cornerRadius = 6.0;
        _toastLabel.clipsToBounds = YES;
        _toastLabel.alpha = 0.0;
        _toastLabel.hidden = YES;
        [_frameBevelView addSubview:_toastLabel];

        CGFloat screenScale = [[UIScreen mainScreen] scale];
        for (int sq = 0; sq < 64; ++sq) {
            CALayer *hl = [CALayer layer];
            hl.contentsScale = screenScale;
            hl.hidden = YES;
            [_highlightsContainer addSublayer:hl];
            _highlightLayers[sq] = hl;

            CALayer *pl = [CALayer layer];
            pl.contentsGravity = kCAGravityResizeAspect;
            pl.contentsScale = screenScale;
            pl.shadowColor = [UIColor blackColor].CGColor;
            pl.shadowOpacity = 0.0;
            pl.hidden = YES;
            [_piecesContainer addSublayer:pl];
            _pieceLayers[sq] = pl;

            CALayer *dl = [CALayer layer];
            dl.contentsScale = screenScale;
            dl.hidden = YES;
            [_legalDotsContainer addSublayer:dl];
            _legalDotLayers[sq] = dl;
        }

        _position = [[CKChessPosition alloc] init];
        [self applyTheme];
        [self reloadPositionAnimated:NO];

        UITapGestureRecognizer *twoFingerTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(clearAnnotations)];
        twoFingerTap.numberOfTouchesRequired = 2;
        [self addGestureRecognizer:twoFingerTap];

        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(applyTheme)
                                                     name:CKThemeDidChangeNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setPosition:(CKChessPosition *)position {
    [self setPosition:position animated:NO];
}

- (void)setPosition:(CKChessPosition *)position animated:(BOOL)animated {
    NSAssert(position != nil, @"nil position passed to setPosition:animated:");
    if (_position && position && _position != position) {
        [_positionHistory addObject:_position];
        if (_positionHistory.count > 200) {
            [_positionHistory removeObjectAtIndex:0];
        }
    }
    _position = position ?: [[CKChessPosition alloc] init];
    _selectedSquare = -1;
    _legalTargetsForSelected = nil;
    [self dismissPromoPopover];
    [self reloadPositionAnimated:animated];
}

- (void)takebackLastMove {
    if (_positionHistory.count == 0) return;
    CKChessPosition *prev = [_positionHistory lastObject];
    [_positionHistory removeLastObject];
    _position = prev;
    _selectedSquare = -1;
    _legalTargetsForSelected = nil;
    [self dismissPromoPopover];
    [self reloadPositionAnimated:YES];
}

- (void)resetPositionHistory {
    [_positionHistory removeAllObjects];
}

- (void)setMoveList:(NSArray *)moveList {
    _moveList = [moveList copy];
    if (_moveList.count > 0) {
        NSInteger ply = (NSInteger)_moveList.count;
        NSInteger moveNum = (ply + 1) / 2;
        NSString *dots = (ply % 2 == 1) ? @"." : @"...";
        _moveBadgeLabel.text = [NSString stringWithFormat:@" %ld%@%@ ", (long)moveNum, dots, _moveList.lastObject];
        _moveBadgeLabel.hidden = NO;
        [self setNeedsLayout];
    } else {
        _moveBadgeLabel.text = nil;
        _moveBadgeLabel.hidden = YES;
    }
}

- (void)setFlipped:(BOOL)flipped {
    if (_flipped == flipped) return;
    _flipped = flipped;
    _draggingSquare = -1;
    _isDragging = NO;
    _annotationLayer.flipped = flipped;
    _coordinatesDirty = YES;
    [self setNeedsLayout];
    [self reloadPositionAnimated:NO];
}

- (void)setTabletopFlipBlackPieces:(BOOL)tabletopFlipBlackPieces {
    _tabletopFlipBlackPieces = tabletopFlipBlackPieces;
    [self reloadPositionAnimated:NO];
}

- (void)selectSquareForPreview:(NSInteger)sq {
    _selectedSquare = sq;
    if (sq >= 0) {
        _legalTargetsForSelected = [self.position legalMovesFromSquare:sq];
    } else {
        _legalTargetsForSelected = nil;
    }
    [self refreshHighlights];
}

- (void)setLastMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq {
    if (_lastMoveFrom == fromSq && _lastMoveTo == toSq) return;
    _lastMoveFrom = fromSq;
    _lastMoveTo = toSq;
    [self refreshHighlights];
}

- (void)clearPremove {
    _premoveFrom = -1;
    _premoveTo = -1;
    _premovePromo = nil;
    [self refreshHighlights];
}

- (void)setAnnotations:(NSArray *)annotations {
    [_userAnnotations removeAllObjects];
    if (annotations) [_userAnnotations addObjectsFromArray:annotations];
    _annotationLayer.annotations = [_userAnnotations copy];
}

- (void)clearAnnotations {
    [_userAnnotations removeAllObjects];
    [_annotationLayer removeAllAnnotations];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    _frameBevelView.backgroundColor = [tm boardFrameColor];
    _boardImageView.image = [tm boardImage];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (int sq = 0; sq < 64; ++sq) {
        NSString *code = _squarePieces[sq];
        if (!code) continue;
        UIImage *img = [tm pieceImageForCode:code];
        _pieceLayers[sq].contents = img ? (__bridge id)img.CGImage : nil;
        _pieceLayers[sq].hidden = (img == nil);
    }
    [CATransaction commit];
    _coordinatesDirty = YES;
    [self refreshHighlights];
    [self setNeedsLayout];
}

- (CGRect)boardInnerRect {
    CGFloat sz = MIN(self.bounds.size.width, self.bounds.size.height);
    CKThemeManager *tm = [CKThemeManager sharedManager];
    CGFloat framePad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? 10.0 : 4.0;
    if (tm.coordinateMode == CKCoordOutside) {
        framePad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? 18.0 : 14.0;
    }
    CGFloat boardSz = MAX(0, sz - 2.0 * framePad);
    return CGRectMake(framePad, framePad, boardSz, boardSz);
}

- (CGRect)rectForSquare:(NSInteger)sq {
    CGFloat boardSz = _boardImageView.bounds.size.width;
    CGFloat s = boardSz / 8.0;
    int f = (int)(sq & 7);
    int r = (int)(sq >> 3);
    int col = self.flipped ? (7 - f) : f;
    int row = self.flipped ? r : (7 - r);
    return CGRectMake(col * s, row * s, s, s);
}

- (NSInteger)squareAtBoardPoint:(CGPoint)pt {
    CGFloat boardSz = _boardImageView.bounds.size.width;
    if (boardSz <= 0) return -1;
    if (pt.x < 0 || pt.y < 0 || pt.x >= boardSz || pt.y >= boardSz) return -1;
    CGFloat s = boardSz / 8.0;
    int col = (int)(pt.x / s);
    int row = (int)(pt.y / s);
    col = MAX(0, MIN(7, col));
    row = MAX(0, MIN(7, row));
    int f = self.flipped ? (7 - col) : col;
    int r = self.flipped ? row : (7 - row);
    return (r << 3) | f;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat sz = MIN(self.bounds.size.width, self.bounds.size.height);
    CGFloat ox = (self.bounds.size.width - sz) * 0.5;
    CGFloat oy = (self.bounds.size.height - sz) * 0.5;
    _frameBevelView.frame = CGRectMake(ox, oy, sz, sz);
    if (sz > 0) {
        _frameBevelView.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:_frameBevelView.bounds cornerRadius:5.0].CGPath;
    }

    CGRect inner = [self boardInnerRect];
    _boardImageView.frame = inner;
    _coordContainer.frame = _frameBevelView.bounds;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _frameTopHighlight.frame = CGRectMake(2, 0.5, MAX(0, sz - 4), 0.5);
    _boardInnerLip.frame = CGRectInset(inner, -1.0, -1.0);
    _highlightsContainer.frame = _boardImageView.bounds;
    _piecesContainer.frame = _boardImageView.bounds;
    _legalDotsContainer.frame = _boardImageView.bounds;
    _annotationLayer.frame = _boardImageView.bounds;

    for (int sq = 0; sq < 64; ++sq) {
        CGRect r = [self rectForSquare:sq];
        _highlightLayers[sq].frame = r;
        _legalDotLayers[sq].frame = r;
        if (sq != _draggingSquare) {
            _pieceLayers[sq].frame = CGRectInset(r, r.size.width * 0.04, r.size.height * 0.04);
        }
    }
    [CATransaction commit];

    if (!CGSizeEqualToSize(_lastLayoutSize, self.bounds.size)) {
        _lastLayoutSize = self.bounds.size;
        _coordinatesDirty = YES;
    }
    if (_coordinatesDirty) {
        [self rebuildCoordinates];
        _coordinatesDirty = NO;
    }

    if (!_moveBadgeLabel.hidden) {
        CGSize badgeSz = [_moveBadgeLabel sizeThatFits:CGSizeMake(sz * 0.5, 18.0)];
        CGFloat bw = MIN(sz * 0.45, badgeSz.width + 8.0);
        _moveBadgeLabel.frame = CGRectMake(CGRectGetMaxX(inner) - bw - 4.0, CGRectGetMinY(inner) + 4.0, bw, 16.0);
    }
    if (!_toastLabel.hidden) {
        CGSize toastSz = [_toastLabel sizeThatFits:CGSizeMake(sz * 0.8, 28.0)];
        CGFloat tw = MIN(sz - 24.0, MAX(120.0, toastSz.width + 20.0));
        _toastLabel.frame = CGRectMake((sz - tw) * 0.5, sz - 36.0, tw, 24.0);
    }
}

- (void)setHideCoordinatesOverride:(BOOL)hideCoordinatesOverride {
    if (_hideCoordinatesOverride == hideCoordinatesOverride) return;
    _hideCoordinatesOverride = hideCoordinatesOverride;
    _coordinatesDirty = YES;
    [self setNeedsLayout];
}

- (void)rebuildCoordinates {
    for (UILabel *lbl in _coordLabels) [lbl removeFromSuperview];
    [_coordLabels removeAllObjects];

    if (self.hideCoordinatesOverride) return;
    CKCoordMode mode = [[CKThemeManager sharedManager] coordinateMode];
    if (mode == CKCoordOff) return;

    CGRect inner = _boardImageView.frame;
    CGFloat s = inner.size.width / 8.0;
    if (s <= 0) return;

    UIFont *font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:MAX(8.0, MIN(11.0, s * 0.16))];
    UIColor *darkSqText = [UIColor colorWithRed:0xF5/255.0 green:0xED/255.0 blue:0xE0/255.0 alpha:0.86];
    UIColor *lightSqText = [UIColor colorWithRed:0x2A/255.0 green:0x1A/255.0 blue:0x10/255.0 alpha:0.80];
    UIColor *outsideText = [[CKThemeManager sharedManager] secondaryTextColor];

    int bottomRank = self.flipped ? 7 : 0;
    int leftFile = self.flipped ? 7 : 0;

    for (int i = 0; i < 8; ++i) {
        int fileIdx = self.flipped ? (7 - i) : i;
        int rankIdx = self.flipped ? i : (7 - i);

        UILabel *fl = [[UILabel alloc] initWithFrame:CGRectZero];
        fl.backgroundColor = [UIColor clearColor];
        fl.font = font;
        if (mode == CKCoordOutside) {
            BOOL light = [[CKThemeManager sharedManager] isLightSkin];
            fl.textColor = outsideText;
            fl.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.65];
            fl.shadowOffset = CGSizeMake(0, light ? 1 : -1);
            fl.textAlignment = NSTextAlignmentCenter;
            fl.frame = CGRectMake(inner.origin.x + i * s, CGRectGetMaxY(inner) + 1, s, 12);
        } else {
            BOOL isLight = ((fileIdx + bottomRank) % 2 == 1);
            fl.textColor = isLight ? lightSqText : darkSqText;
            fl.textAlignment = NSTextAlignmentRight;
            fl.frame = CGRectMake(inner.origin.x + i * s, CGRectGetMaxY(inner) - 13, s - 2, 12);
        }
        fl.text = [NSString stringWithFormat:@"%c", 'a' + fileIdx];
        [_coordContainer addSubview:fl];
        [_coordLabels addObject:fl];

        UILabel *rl = [[UILabel alloc] initWithFrame:CGRectZero];
        rl.backgroundColor = [UIColor clearColor];
        rl.font = font;
        if (mode == CKCoordOutside) {
            BOOL light = [[CKThemeManager sharedManager] isLightSkin];
            rl.textColor = outsideText;
            rl.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.65];
            rl.shadowOffset = CGSizeMake(0, light ? 1 : -1);
            rl.textAlignment = NSTextAlignmentCenter;
            rl.frame = CGRectMake(1, inner.origin.y + i * s, inner.origin.x - 2, s);
        } else {
            BOOL isLight = ((leftFile + rankIdx) % 2 == 1);
            rl.textColor = isLight ? lightSqText : darkSqText;
            rl.textAlignment = NSTextAlignmentLeft;
            rl.frame = CGRectMake(inner.origin.x + 2, inner.origin.y + i * s + 1, 12, 12);
        }
        rl.text = [NSString stringWithFormat:@"%d", rankIdx + 1];
        [_coordContainer addSubview:rl];
        [_coordLabels addObject:rl];
    }
}

- (void)reloadPositionAnimated:(BOOL)animated {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    NSTimeInterval dur = (animated && tm.animationDuration > 0.0) ? tm.animationDuration : 0.0;

    NSString *newCodes[64];
    for (int sq = 0; sq < 64; ++sq) {
        newCodes[sq] = [self.position pieceCodeAtSquare:sq];
    }

    if (!animated || dur <= 0.0 || _boardImageView.bounds.size.width <= 0.0) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        for (int sq = 0; sq < 64; ++sq) {
            NSString *code = newCodes[sq];
            _squarePieces[sq] = code;
            CALayer *pl = _pieceLayers[sq];
            pl.zPosition = 0;
            pl.shadowOpacity = 0.0;
            if (code) {
                UIImage *img = [tm pieceImageForCode:code];
                pl.contents = img ? (__bridge id)img.CGImage : nil;
                pl.hidden = (img == nil);
                CGRect r = [self rectForSquare:sq];
                pl.frame = CGRectInset(r, r.size.width * 0.04, r.size.height * 0.04);
                BOOL flipBlack = self.tabletopFlipBlackPieces && [code hasPrefix:@"b"];
                pl.transform = flipBlack ? CATransform3DMakeRotation(M_PI, 0, 0, 1) : CATransform3DIdentity;
            } else {
                pl.contents = nil;
                pl.hidden = YES;
            }
        }
        [CATransaction commit];
        [self refreshHighlights];
        return;
    }

    // Square-to-square layer diffing so pieces glide smoothly at 60fps
    CALayer *oldLayers[64];
    NSString *oldCodes[64];
    BOOL oldUsed[64];
    BOOL newFilled[64];
    NSMutableArray *freeLayers = [NSMutableArray array];
    NSMutableArray *movedLayers = [NSMutableArray array];

    for (int sq = 0; sq < 64; ++sq) {
        oldLayers[sq] = _pieceLayers[sq];
        oldCodes[sq] = _squarePieces[sq];
        oldUsed[sq] = NO;
        newFilled[sq] = NO;

        if (oldCodes[sq] && newCodes[sq] && [oldCodes[sq] isEqualToString:newCodes[sq]]) {
            // Unchanged square: keep layer in place
            oldUsed[sq] = YES;
            newFilled[sq] = YES;
            _pieceLayers[sq] = oldLayers[sq];
            _squarePieces[sq] = newCodes[sq];
        }
    }

    // Match departed -> arrived pieces of same code (handles normal moves, captures, castling)
    for (int toSq = 0; toSq < 64; ++toSq) {
        if (newFilled[toSq] || !newCodes[toSq]) continue;
        NSString *want = newCodes[toSq];
        int bestFrom = -1;
        int bestDist = 9999;
        for (int fromSq = 0; fromSq < 64; ++fromSq) {
            if (oldUsed[fromSq] || !oldCodes[fromSq]) continue;
            if (![oldCodes[fromSq] isEqualToString:want]) continue;
            if (fromSq == _lastMoveFrom && toSq == _lastMoveTo) {
                bestFrom = fromSq;
                break;
            }
            int d = abs((toSq & 7) - (fromSq & 7)) + abs((toSq >> 3) - (fromSq >> 3));
            if (d < bestDist) {
                bestDist = d;
                bestFrom = fromSq;
            }
        }
        if (bestFrom >= 0) {
            oldUsed[bestFrom] = YES;
            newFilled[toSq] = YES;
            _pieceLayers[toSq] = oldLayers[bestFrom];
            _squarePieces[toSq] = want;
            [movedLayers addObject:@{@"layer": oldLayers[bestFrom], @"sq": @(toSq), @"code": want}];
        }
    }

    // Match pawn -> promoted piece (two-step animation: slide pawn, then swap to promoted piece)
    for (int toSq = 0; toSq < 64; ++toSq) {
        if (newFilled[toSq] || !newCodes[toSq]) continue;
        NSString *want = newCodes[toSq];
        if (want.length < 2 || [want hasSuffix:@"P"] || [want hasSuffix:@"K"]) continue;
        NSString *pawnCode = [[want substringToIndex:1] stringByAppendingString:@"P"];
        int toRank = toSq >> 3;
        if (([want hasPrefix:@"w"] && toRank != 7) || ([want hasPrefix:@"b"] && toRank != 0)) continue;

        int bestFrom = -1;
        for (int fromSq = 0; fromSq < 64; ++fromSq) {
            if (oldUsed[fromSq] || !oldCodes[fromSq]) continue;
            if (![oldCodes[fromSq] isEqualToString:pawnCode]) continue;
            if (fromSq == _lastMoveFrom && toSq == _lastMoveTo) {
                bestFrom = fromSq;
                break;
            }
            int dFile = abs((toSq & 7) - (fromSq & 7));
            int dRank = abs((toSq >> 3) - (fromSq >> 3));
            if (dFile <= 1 && dRank == 1) {
                bestFrom = fromSq;
            }
        }
        if (bestFrom >= 0) {
            oldUsed[bestFrom] = YES;
            newFilled[toSq] = YES;
            _pieceLayers[toSq] = oldLayers[bestFrom];
            _squarePieces[toSq] = want;
            [movedLayers addObject:@{@"layer": oldLayers[bestFrom], @"sq": @(toSq), @"code": pawnCode, @"promoCode": want}];
        }
    }

    // Collect remaining unused old layers
    for (int sq = 0; sq < 64; ++sq) {
        if (!oldUsed[sq]) {
            [freeLayers addObject:oldLayers[sq]];
        }
    }

    // Place any newly appearing / promoted pieces using free layers (without animating from old random square)
    NSMutableArray *spawnedItems = [NSMutableArray array];
    for (int toSq = 0; toSq < 64; ++toSq) {
        if (newFilled[toSq]) continue;
        CALayer *pl = freeLayers.lastObject;
        if (pl) [freeLayers removeLastObject];
        else {
            pl = [CALayer layer];
            pl.contentsGravity = kCAGravityResizeAspect;
            pl.contentsScale = [[UIScreen mainScreen] scale];
            [_piecesContainer addSublayer:pl];
        }
        _pieceLayers[toSq] = pl;
        _squarePieces[toSq] = newCodes[toSq];
        [spawnedItems addObject:@{@"layer": pl, @"sq": @(toSq), @"code": newCodes[toSq] ?: @""}];
    }

    // Snap spawned & hidden layers with actions disabled first
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (NSDictionary *item in spawnedItems) {
        CALayer *pl = item[@"layer"];
        NSInteger sq = [item[@"sq"] integerValue];
        NSString *code = item[@"code"];
        pl.zPosition = 0;
        pl.shadowOpacity = 0.0;
        if (code.length > 0) {
            UIImage *img = [tm pieceImageForCode:code];
            pl.contents = img ? (__bridge id)img.CGImage : nil;
            pl.hidden = (img == nil);
            CGRect r = [self rectForSquare:sq];
            pl.frame = CGRectInset(r, r.size.width * 0.04, r.size.height * 0.04);
            BOOL flipBlack = self.tabletopFlipBlackPieces && [code hasPrefix:@"b"];
            pl.transform = flipBlack ? CATransform3DMakeRotation(M_PI, 0, 0, 1) : CATransform3DIdentity;
        } else {
            pl.contents = nil;
            pl.hidden = YES;
        }
    }
    for (CALayer *unused in freeLayers) {
        unused.contents = nil;
        unused.hidden = YES;
        unused.zPosition = 0;
    }
    [CATransaction commit];

    // Animate moved pieces smoothly across squares
    if (movedLayers.count > 0) {
        [CATransaction begin];
        [CATransaction setAnimationDuration:dur];
        [CATransaction setAnimationTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut]];
        [CATransaction setCompletionBlock:^{
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            for (NSDictionary *item in movedLayers) {
                CALayer *pl = item[@"layer"];
                pl.zPosition = 0;
                NSString *promoCode = item[@"promoCode"];
                if (promoCode.length > 0) {
                    UIImage *promoImg = [tm pieceImageForCode:promoCode];
                    pl.contents = promoImg ? (__bridge id)promoImg.CGImage : nil;
                    pl.hidden = (promoImg == nil);
                }
            }
            [CATransaction commit];
        }];
        for (NSDictionary *item in movedLayers) {
            CALayer *pl = item[@"layer"];
            NSInteger sq = [item[@"sq"] integerValue];
            NSString *code = item[@"code"];
            UIImage *img = [tm pieceImageForCode:code];
            pl.contents = img ? (__bridge id)img.CGImage : nil;
            pl.hidden = (img == nil);
            pl.zPosition = 20.0;
            pl.shadowOpacity = 0.0;
            CGRect r = [self rectForSquare:sq];
            pl.frame = CGRectInset(r, r.size.width * 0.04, r.size.height * 0.04);
            BOOL flipBlack = self.tabletopFlipBlackPieces && [code hasPrefix:@"b"];
            pl.transform = flipBlack ? CATransform3DMakeRotation(M_PI, 0, 0, 1) : CATransform3DIdentity;
        }
        [CATransaction commit];
    }

    [self refreshHighlights];
}

- (void)refreshHighlights {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    NSInteger checkSq = -1;
    if (tm.highlightCheck && [self.position isInCheck]) {
        checkSq = [self.position kingSquareForColor:self.position.sideToMove];
    }

    NSSet *legalSet = nil;
    if (tm.showLegalMoves && _selectedSquare >= 0 && _legalTargetsForSelected.count > 0) {
        NSMutableSet *s = [NSMutableSet set];
        for (CKMoveObj *m in _legalTargetsForSelected) {
            [s addObject:@(m.displayToSquare)];
        }
        legalSet = s;
    }

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (int sq = 0; sq < 64; ++sq) {
        CALayer *hl = _highlightLayers[sq];
        hl.backgroundColor = [UIColor clearColor].CGColor;
        hl.hidden = YES;

        if (sq == _selectedSquare) {
            hl.backgroundColor = [UIColor colorWithRed:0.88 green:0.65 blue:0.25 alpha:0.42].CGColor;
            hl.hidden = NO;
        } else if (sq == _premoveFrom || sq == _premoveTo) {
            hl.backgroundColor = [UIColor colorWithRed:0.28 green:0.42 blue:0.82 alpha:0.42].CGColor;
            hl.hidden = NO;
        } else if (tm.showLastMove && (sq == _lastMoveFrom || sq == _lastMoveTo)) {
            hl.backgroundColor = [UIColor colorWithRed:0.86 green:0.68 blue:0.26 alpha:0.32].CGColor;
            hl.hidden = NO;
        }

        if (sq == checkSq) {
            hl.backgroundColor = [UIColor colorWithRed:0.82 green:0.16 blue:0.14 alpha:0.55].CGColor;
            hl.hidden = NO;
        }

        CALayer *dl = _legalDotLayers[sq];
        if (legalSet && [legalSet containsObject:@(sq)]) {
            CGRect r = [self rectForSquare:sq];
            BOOL hasEnemy = ([self.position pieceCodeAtSquare:sq] != nil);
            dl.hidden = NO;
            dl.sublayers = nil;
            CAShapeLayer *shape = [CAShapeLayer layer];
            shape.contentsScale = [[UIScreen mainScreen] scale];
            shape.frame = dl.bounds;
            if (hasEnemy) {
                shape.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(dl.bounds, r.size.width * 0.08, r.size.height * 0.08)].CGPath;
                shape.fillColor = [UIColor clearColor].CGColor;
                shape.strokeColor = [UIColor colorWithRed:0.12 green:0.08 blue:0.04 alpha:0.38].CGColor;
                shape.lineWidth = MAX(2.5, r.size.width * 0.09);
            } else {
                CGFloat dotR = r.size.width * 0.16;
                CGRect dotRect = CGRectMake((r.size.width - dotR * 2) * 0.5, (r.size.height - dotR * 2) * 0.5, dotR * 2, dotR * 2);
                shape.path = [UIBezierPath bezierPathWithOvalInRect:dotRect].CGPath;
                shape.fillColor = [UIColor colorWithRed:0.12 green:0.08 blue:0.04 alpha:0.32].CGColor;
            }
            [dl addSublayer:shape];
        } else {
            dl.hidden = YES;
        }
    }
    [CATransaction commit];
}

#pragma mark - Touch Handling

- (BOOL)canInteractWithColor:(NSInteger)pieceColor {
    if (!self.interactive || pieceColor < 0) return NO;
    if (self.allowedColor >= 0 && pieceColor != self.allowedColor) return NO;
    if (pieceColor == self.position.sideToMove) return YES;
    return self.allowPremoves && [[CKThemeManager sharedManager] enablePremoves];
}

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event {
    [self dismissPromoPopover];
    UITouch *touch = [touches anyObject];
    CGPoint pt = [touch locationInView:_boardImageView];
    NSInteger sq = [self squareAtBoardPoint:pt];
    if (sq < 0) return;

    if (self.arrowDrawingMode) {
        _arrowStartSquare = sq;
        return;
    }

    if ([self.delegate respondsToSelector:@selector(boardView:didTapSquare:)]) {
        [self.delegate boardView:self didTapSquare:sq];
        if (!self.interactive) return;
    }

    if (!self.interactive) return;

    CKMoveInputMode inputMode = [[CKThemeManager sharedManager] moveInputMode];

    // If a square is already selected and user taps a destination (disabled in Drag-only mode)
    if (inputMode != CKMoveInputDrag && _selectedSquare >= 0 && sq != _selectedSquare) {
        if ([self tryExecuteOrQueueFrom:_selectedSquare to:sq]) {
            _selectedSquare = -1;
            _legalTargetsForSelected = nil;
            [self refreshHighlights];
            return;
        }
    }

    NSInteger pc = [self.position pieceColorAtSquare:sq];
    if ([self canInteractWithColor:pc]) {
        _selectedSquare = sq;
        if (pc == self.position.sideToMove) {
            _legalTargetsForSelected = [self.position legalMovesFromSquare:sq];
        } else {
            _legalTargetsForSelected = nil;
        }
        [self refreshHighlights];

        if (inputMode != CKMoveInputTap) {
            _draggingSquare = sq;
            _dragStartPoint = pt;
            _isDragging = NO;
        }
    } else {
        _selectedSquare = -1;
        _legalTargetsForSelected = nil;
        if (self.premoveFrom >= 0) {
            [self clearPremove];
            [self showBoardToast:@"Premove cancelled"];
            if ([self.delegate respondsToSelector:@selector(boardViewDidClearPremove:)]) {
                [self.delegate boardViewDidClearPremove:self];
            }
        }
        [self refreshHighlights];
    }
}

- (void)showBoardToast:(NSString *)text {
    if (text.length == 0) return;
    _toastLabel.text = text;
    _toastLabel.hidden = NO;
    _toastLabel.alpha = 1.0;
    [self setNeedsLayout];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.35 delay:0.85 options:UIViewAnimationOptionCurveEaseOut animations:^{
        weakSelf.toastLabel.alpha = 0.0;
    } completion:^(BOOL finished) {
        if (finished && weakSelf.toastLabel.alpha == 0.0) {
            weakSelf.toastLabel.hidden = YES;
        }
    }];
}

- (NSString *)accessibilitySquareName:(NSInteger)sq {
    if (sq < 0 || sq >= 64) return @"";
    int f = (int)(sq & 7);
    int r = (int)(sq >> 3);
    return [NSString stringWithFormat:@"%c%d", 'a' + f, r + 1];
}

- (NSString *)accessibilityPieceNameForCode:(NSString *)code {
    if (code.length < 2) return @"";
    NSString *color = [code hasPrefix:@"w"] ? @"White" : @"Black";
    unichar p = [code characterAtIndex:1];
    NSString *name = @"Piece";
    switch (p) {
        case 'P': name = @"Pawn"; break;
        case 'N': name = @"Knight"; break;
        case 'B': name = @"Bishop"; break;
        case 'R': name = @"Rook"; break;
        case 'Q': name = @"Queen"; break;
        case 'K': name = @"King"; break;
        default: break;
    }
    return [NSString stringWithFormat:@"%@ %@", color, name];
}

- (void)announceAccessibilityMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq isPremove:(BOOL)isPremove {
    if (!UIAccessibilityIsVoiceOverRunning()) return;
    NSString *code = [self.position pieceCodeAtSquare:fromSq];
    NSString *pieceName = [self accessibilityPieceNameForCode:code];
    NSString *prefix = isPremove ? @"Premove " : @"";
    NSString *msg = [NSString stringWithFormat:@"%@%@ from %@ to %@",
                     prefix,
                     pieceName,
                     [self accessibilitySquareName:fromSq],
                     [self accessibilitySquareName:toSq]];
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, msg);
}

- (void)touchesMoved:(NSSet *)touches withEvent:(UIEvent *)event {
    if (self.arrowDrawingMode) return;
    if (_draggingSquare < 0) return;

    UITouch *touch = [touches anyObject];
    CGPoint pt = [touch locationInView:_boardImageView];
    if (!_isDragging && hypot(pt.x - _dragStartPoint.x, pt.y - _dragStartPoint.y) > 4.0) {
        _isDragging = YES;
        CALayer *pl = _pieceLayers[_draggingSquare];
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        pl.zPosition = 100.0;
        pl.shadowColor = [UIColor blackColor].CGColor;
        pl.shadowOffset = CGSizeMake(3, 8);
        pl.shadowRadius = 9.0;
        pl.shadowOpacity = 0.48;
        [CATransaction commit];
    }

    if (_isDragging) {
        CGFloat yOffset = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? -12.0 : -20.0;
        CALayer *pl = _pieceLayers[_draggingSquare];
        CGRect baseR = [self rectForSquare:_draggingSquare];
        CGFloat w = baseR.size.width * 1.18;
        CGFloat h = baseR.size.height * 1.18;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        pl.bounds = CGRectMake(0, 0, w, h);
        pl.position = CGPointMake(pt.x, pt.y + yOffset);
        [CATransaction commit];

        NSInteger hoverSq = [self squareAtBoardPoint:CGPointMake(pt.x, pt.y + yOffset)];
        _annotationLayer.dragHaloSquare = hoverSq;
    }
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
    _annotationLayer.dragHaloSquare = -1;
    UITouch *touch = [touches anyObject];
    CGPoint pt = [touch locationInView:_boardImageView];

    if (self.arrowDrawingMode) {
        NSInteger endSq = [self squareAtBoardPoint:pt];
        if (_arrowStartSquare >= 0 && endSq >= 0) {
            CKBoardAnnotation *existing = nil;
            for (CKBoardAnnotation *a in _userAnnotations) {
                if (a.fromSquare == _arrowStartSquare && a.toSquare == endSq) {
                    existing = a;
                    break;
                }
            }
            if (existing) {
                [_userAnnotations removeObject:existing];
            } else {
                CKBoardAnnotation *ann = [CKBoardAnnotation arrowFrom:_arrowStartSquare to:endSq color:self.arrowColor];
                [_userAnnotations addObject:ann];
            }
            _annotationLayer.annotations = [_userAnnotations copy];
        }
        _arrowStartSquare = -1;
        return;
    }

    if (_draggingSquare >= 0 && _isDragging) {
        CGFloat yOffset = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? -12.0 : -20.0;
        NSInteger dropSq = [self squareAtBoardPoint:CGPointMake(pt.x, pt.y + yOffset)];
        NSInteger fromSq = _draggingSquare;
        _draggingSquare = -1;
        _isDragging = NO;

        CALayer *pl = _pieceLayers[fromSq];
        CGRect r = [self rectForSquare:fromSq];
        CGRect restFrame = CGRectInset(r, r.size.width * 0.04, r.size.height * 0.04);

        if (dropSq >= 0 && dropSq != fromSq) {
            // Restore piece to source square immediately so promo popover,
            // rejected puzzle moves, or slow network moves never leave a piece floating.
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            pl.zPosition = 0;
            pl.shadowOpacity = 0.0;
            pl.frame = restFrame;
            [CATransaction commit];

            if ([self tryExecuteOrQueueFrom:fromSq to:dropSq]) {
                _selectedSquare = -1;
                _legalTargetsForSelected = nil;
                [self refreshHighlights];
            }
        } else {
            // Spring back smoothly in 140ms
            [CATransaction begin];
            [CATransaction setAnimationDuration:0.14];
            [CATransaction setAnimationTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut]];
            pl.zPosition = 0;
            pl.shadowOpacity = 0.0;
            pl.frame = restFrame;
            [CATransaction commit];
        }
    } else {
        _draggingSquare = -1;
        _isDragging = NO;
    }
}

- (void)touchesCancelled:(NSSet *)touches withEvent:(UIEvent *)event {
    _annotationLayer.dragHaloSquare = -1;
    _arrowStartSquare = -1;
    if (_draggingSquare >= 0) {
        NSInteger fromSq = _draggingSquare;
        _draggingSquare = -1;
        _isDragging = NO;
        CALayer *pl = _pieceLayers[fromSq];
        pl.zPosition = 0;
        pl.shadowOpacity = 0.0;
        CGRect r = [self rectForSquare:fromSq];
        [CATransaction begin];
        [CATransaction setAnimationDuration:0.14];
        pl.frame = CGRectInset(r, r.size.width * 0.04, r.size.height * 0.04);
        [CATransaction commit];
    }
}

- (BOOL)tryExecuteOrQueueFrom:(NSInteger)fromSq to:(NSInteger)toSq {
    NSInteger pieceColor = [self.position pieceColorAtSquare:fromSq];
    if (pieceColor < 0) return NO;

    // 1. Live turn move
    if (pieceColor == self.position.sideToMove) {
        NSArray *fromMoves = [self.position legalMovesFromSquare:fromSq];
        CKMoveObj *matched = nil;
        for (CKMoveObj *m in fromMoves) {
            if (m.toSquare == toSq || m.displayToSquare == toSq) {
                matched = m;
                break;
            }
        }
        if (!matched) return NO;

        if (matched.isPromotion && (self.forcePromotionPicker || ![[CKThemeManager sharedManager] autoQueen])) {
            [self showPromotionPopoverFrom:fromSq to:toSq color:pieceColor isPremove:NO];
            return YES;
        }
        NSString *promo = matched.isPromotion ? @"q" : nil;
        [self announceAccessibilityMoveFrom:fromSq to:toSq isPremove:NO];
        if ([self.delegate respondsToSelector:@selector(boardView:didAttemptMoveFrom:to:promotion:)]) {
            [self.delegate boardView:self didAttemptMoveFrom:fromSq to:toSq promotion:promo];
        }
        return YES;
    }

    // 2. Client-side premove
    if (self.allowPremoves && [[CKThemeManager sharedManager] enablePremoves]) {
        if ([self.position isPseudoLegalPremoveFrom:fromSq to:toSq forColor:pieceColor]) {
            NSString *code = [self.position pieceCodeAtSquare:fromSq];
            int toRank = (int)(toSq >> 3);
            BOOL isPawnPromo = [code hasSuffix:@"P"] && ((pieceColor == 0 && toRank == 7) || (pieceColor == 1 && toRank == 0));
            if (isPawnPromo && ![[CKThemeManager sharedManager] autoQueen]) {
                [self showPromotionPopoverFrom:fromSq to:toSq color:pieceColor isPremove:YES];
                return YES;
            }
            _premoveFrom = fromSq;
            _premoveTo = toSq;
            _premovePromo = isPawnPromo ? @"q" : nil;
            [self refreshHighlights];
            [self announceAccessibilityMoveFrom:fromSq to:toSq isPremove:YES];
            if ([self.delegate respondsToSelector:@selector(boardView:didQueuePremoveFrom:to:promotion:)]) {
                [self.delegate boardView:self didQueuePremoveFrom:fromSq to:toSq promotion:_premovePromo];
            }
            return YES;
        }
    }
    return NO;
}

#pragma mark - Promotion Popover

- (void)dismissPromoPopover {
    [_promoPopover removeFromSuperview];
    _promoPopover = nil;
}

- (void)showPromotionPopoverFrom:(NSInteger)fromSq to:(NSInteger)toSq color:(NSInteger)color isPremove:(BOOL)isPremove {
    [self dismissPromoPopover];
    _pendingPromoFrom = fromSq;
    _pendingPromoTo = toSq;
    _pendingPromoIsPremove = isPremove;

    CGRect targetR = [self rectForSquare:toSq];
    CGFloat sq = targetR.size.width;
    BOOL topEdge = (targetR.origin.y < _boardImageView.bounds.size.height * 0.5);

    CGFloat popH = sq * 4.0 + 12.0;
    CGFloat popY = topEdge ? targetR.origin.y : (CGRectGetMaxY(targetR) - popH);
    popY = MAX(2.0, MIN(_boardImageView.bounds.size.height - popH - 2.0, popY));

    UIView *pop = [[UIView alloc] initWithFrame:CGRectMake(targetR.origin.x - 2, popY, sq + 4, popH)];
    pop.backgroundColor = [[CKThemeManager sharedManager] cardColor];
    pop.layer.cornerRadius = 6.0;
    pop.layer.borderWidth = 1.5;
    pop.layer.borderColor = [[CKThemeManager sharedManager] accentColor].CGColor;
    pop.layer.shadowColor = [UIColor blackColor].CGColor;
    pop.layer.shadowOffset = CGSizeMake(0, 3);
    pop.layer.shadowRadius = 6.0;
    pop.layer.shadowOpacity = 0.55;

    NSArray *upper = @[@"Q", @"R", @"B", @"N"];
    NSString *prefix = (color == 0) ? @"w" : @"b";

    for (NSInteger i = 0; i < 4; ++i) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.tag = i;
        btn.frame = CGRectMake(2, 4 + i * sq, sq, sq);
        UIImage *img = [[CKThemeManager sharedManager] pieceImageForCode:[prefix stringByAppendingString:upper[i]]];
        [btn setImage:img forState:UIControlStateNormal];
        [btn addTarget:self action:@selector(promoChoiceTapped:) forControlEvents:UIControlEventTouchUpInside];
        [pop addSubview:btn];
    }

    [_frameBevelView addSubview:pop];
    pop.frame = CGRectOffset(pop.frame,
                             _boardImageView.frame.origin.x - _boardImageView.bounds.origin.x,
                             _boardImageView.frame.origin.y - _boardImageView.bounds.origin.y);
    _promoPopover = pop;
}

- (void)promoChoiceTapped:(UIButton *)sender {
    NSArray *choices = @[@"q", @"r", @"b", @"n"];
    NSString *promo = choices[sender.tag];
    [self dismissPromoPopover];

    if (_pendingPromoIsPremove) {
        _premoveFrom = _pendingPromoFrom;
        _premoveTo = _pendingPromoTo;
        _premovePromo = promo;
        [self refreshHighlights];
        if ([self.delegate respondsToSelector:@selector(boardView:didQueuePremoveFrom:to:promotion:)]) {
            [self.delegate boardView:self didQueuePremoveFrom:_pendingPromoFrom to:_pendingPromoTo promotion:promo];
        }
    } else {
        if ([self.delegate respondsToSelector:@selector(boardView:didAttemptMoveFrom:to:promotion:)]) {
            [self.delegate boardView:self didAttemptMoveFrom:_pendingPromoFrom to:_pendingPromoTo promotion:promo];
        }
    }
}

@end
