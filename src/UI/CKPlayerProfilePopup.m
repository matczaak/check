#import "CKPlayerProfilePopup.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKLichessAPI.h"
#import "CKAuthManager.h"
#import <QuartzCore/QuartzCore.h>

static const NSInteger kCKProfilePopupTag = 948271;

@interface CKProfileBubbleCardView : UIView
@property (nonatomic, assign) BOOL arrowPointsUp;
@property (nonatomic, assign) CGFloat arrowX; // in local coordinates
@property (nonatomic, assign) CGFloat arrowHeight;
@property (nonatomic, strong) UIColor *fillColor;
@property (nonatomic, strong) UIColor *borderColor;
@end

@implementation CKProfileBubbleCardView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        _arrowHeight = 9.0;
        _arrowPointsUp = YES;
        _arrowX = 40.0;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    CGFloat ah = _arrowHeight;
    CGFloat aw = 16.0;
    CGFloat r = 9.0;
    CGFloat inset = 1.0;

    CGRect box = _arrowPointsUp
        ? CGRectMake(inset, ah + inset, rect.size.width - inset * 2.0, rect.size.height - ah - inset * 2.0)
        : CGRectMake(inset, inset, rect.size.width - inset * 2.0, rect.size.height - ah - inset * 2.0);

    CGFloat minX = CGRectGetMinX(box);
    CGFloat maxX = CGRectGetMaxX(box);
    CGFloat minY = CGRectGetMinY(box);
    CGFloat maxY = CGRectGetMaxY(box);

    CGFloat ax = MAX(minX + r + aw * 0.5 + 2.0, MIN(maxX - r - aw * 0.5 - 2.0, _arrowX));

    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(minX + r, minY)];
    if (_arrowPointsUp) {
        [path addLineToPoint:CGPointMake(ax - aw * 0.5, minY)];
        [path addLineToPoint:CGPointMake(ax, minY - ah)];
        [path addLineToPoint:CGPointMake(ax + aw * 0.5, minY)];
    }
    [path addLineToPoint:CGPointMake(maxX - r, minY)];
    [path addArcWithCenter:CGPointMake(maxX - r, minY + r) radius:r startAngle:-M_PI_2 endAngle:0 clockwise:YES];
    [path addLineToPoint:CGPointMake(maxX, maxY - r)];
    [path addArcWithCenter:CGPointMake(maxX - r, maxY - r) radius:r startAngle:0 endAngle:M_PI_2 clockwise:YES];
    if (!_arrowPointsUp) {
        [path addLineToPoint:CGPointMake(ax + aw * 0.5, maxY)];
        [path addLineToPoint:CGPointMake(ax, maxY + ah)];
        [path addLineToPoint:CGPointMake(ax - aw * 0.5, maxY)];
    }
    [path addLineToPoint:CGPointMake(minX + r, maxY)];
    [path addArcWithCenter:CGPointMake(minX + r, maxY - r) radius:r startAngle:M_PI_2 endAngle:M_PI clockwise:YES];
    [path addLineToPoint:CGPointMake(minX, minY + r)];
    [path addArcWithCenter:CGPointMake(minX + r, minY + r) radius:r startAngle:M_PI endAngle:3.0 * M_PI_2 clockwise:YES];
    [path closePath];

    CGContextSaveGState(ctx);
    [(self.fillColor ?: [UIColor colorWithWhite:0.14 alpha:0.97]) setFill];
    [path fill];
    [(self.borderColor ?: [UIColor colorWithWhite:0.35 alpha:1.0]) setStroke];
    path.lineWidth = 1.25;
    [path stroke];
    CGContextRestoreGState(ctx);
}

@end

@interface CKPlayerProfilePopup ()
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *titleBadge;
@property (nonatomic, copy) NSString *flagCode;
@property (nonatomic, weak) UIView *anchorView;
@property (nonatomic, assign) BOOL isFollowing;
@property (nonatomic, assign) BOOL isOnline;
@property (nonatomic, assign) BOOL followInFlight;
@property (nonatomic, strong) NSDictionary *profileData;

@property (nonatomic, strong) UIControl *backdropControl;
@property (nonatomic, strong) CKProfileBubbleCardView *cardView;
@property (nonatomic, strong) UIView *contentView;

@property (nonatomic, strong) UIView *onlineDot;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UIImageView *flagView;
@property (nonatomic, strong) UILabel *subHeaderLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;

@property (nonatomic, strong) UIView *ratingsContainer;
@property (nonatomic, strong) NSArray *ratingValueLabels;
@property (nonatomic, strong) UIView *divider1;

@property (nonatomic, strong) UILabel *gamesTitleLabel;
@property (nonatomic, strong) UILabel *gamesValueLabel;
@property (nonatomic, strong) UILabel *playTimeTitleLabel;
@property (nonatomic, strong) UILabel *playTimeValueLabel;
@property (nonatomic, strong) UILabel *joinedTitleLabel;
@property (nonatomic, strong) UILabel *joinedValueLabel;
@property (nonatomic, strong) UIView *divider2;

@property (nonatomic, strong) CKBrassButton *moreBtn;
@property (nonatomic, strong) CKBrassButton *followBtn;
@property (nonatomic, strong) CKBrassButton *challengeBtn;
@end

@implementation CKPlayerProfilePopup

+ (void)dismissInContainer:(UIView *)containerView {
    if (!containerView) return;
    UIView *existing = [containerView viewWithTag:kCKProfilePopupTag];
    if ([existing isKindOfClass:[CKPlayerProfilePopup class]]) {
        [(CKPlayerProfilePopup *)existing dismissAnimated:NO];
    }
}

+ (instancetype)showForUsername:(NSString *)username
                          title:(NSString *)title
                       flagCode:(NSString *)flagCode
                       fromView:(UIView *)anchorView
                    inContainer:(UIView *)containerView {
    NSString *cleanUser = [username stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (cleanUser.length == 0 || !containerView) return nil;

    [self dismissInContainer:containerView];

    CKPlayerProfilePopup *popup = [[CKPlayerProfilePopup alloc] initWithFrame:containerView.bounds
                                                                     username:cleanUser
                                                                        title:title
                                                                     flagCode:flagCode
                                                                   anchorView:anchorView];
    popup.tag = kCKProfilePopupTag;
    popup.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [containerView addSubview:popup];
    [popup presentAnimated];
    [popup fetchProfileData];
    return popup;
}

- (instancetype)initWithFrame:(CGRect)frame
                     username:(NSString *)username
                        title:(NSString *)title
                     flagCode:(NSString *)flagCode
                   anchorView:(UIView *)anchorView {
    self = [super initWithFrame:frame];
    if (self) {
        _username = [username copy];
        _titleBadge = [title copy];
        _flagCode = [flagCode copy];
        _anchorView = anchorView;

        self.backgroundColor = [UIColor clearColor];

        _backdropControl = [[UIControl alloc] initWithFrame:self.bounds];
        _backdropControl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _backdropControl.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.22];
        [_backdropControl addTarget:self action:@selector(backdropTapped) forControlEvents:UIControlEventTouchDown];
        [self addSubview:_backdropControl];

        _cardView = [[CKProfileBubbleCardView alloc] initWithFrame:CGRectZero];
        _cardView.layer.shadowColor = [UIColor blackColor].CGColor;
        _cardView.layer.shadowOpacity = 0.45;
        _cardView.layer.shadowOffset = CGSizeMake(0, 6);
        _cardView.layer.shadowRadius = 12.0;
        [self addSubview:_cardView];

        _contentView = [[UIView alloc] initWithFrame:CGRectZero];
        _contentView.backgroundColor = [UIColor clearColor];
        [_cardView addSubview:_contentView];

        [self buildSubviews];
        [self applyThemeAndInitialHeader];
        [self positionCard];
    }
    return self;
}

- (BOOL)isSelfProfile {
    NSString *me = [[CKAuthManager sharedManager] username];
    return (me.length > 0 && [[me lowercaseString] isEqualToString:[_username lowercaseString]]);
}

- (BOOL)canShowSocialActions {
    return [[CKAuthManager sharedManager] isSignedIn] && ![self isSelfProfile];
}

- (void)buildSubviews {
    CKThemeManager *tm = [CKThemeManager sharedManager];

    _onlineDot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 9, 9)];
    _onlineDot.layer.cornerRadius = 4.5;
    _onlineDot.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.5];
    [_contentView addSubview:_onlineDot];

    _nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _nameLabel.backgroundColor = [UIColor clearColor];
    _nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_contentView addSubview:_nameLabel];

    _flagView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _flagView.contentMode = UIViewContentModeScaleAspectFit;
    _flagView.hidden = YES;
    [_contentView addSubview:_flagView];

    _subHeaderLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subHeaderLabel.backgroundColor = [UIColor clearColor];
    _subHeaderLabel.font = [UIFont fontWithName:@"HelveticaNeue" size:11.0];
    _subHeaderLabel.textColor = [tm secondaryTextColor];
    _subHeaderLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_contentView addSubview:_subHeaderLabel];

    _spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:[tm isLightSkin] ? UIActivityIndicatorViewStyleGray : UIActivityIndicatorViewStyleWhite];
    _spinner.hidesWhenStopped = YES;
    _spinner.transform = CGAffineTransformMakeScale(0.75, 0.75);
    [_spinner startAnimating];
    [_contentView addSubview:_spinner];

    // 4-column ratings grid: Bullet, Blitz, Rapid, Classical
    _ratingsContainer = [[UIView alloc] initWithFrame:CGRectZero];
    _ratingsContainer.layer.cornerRadius = 6.0;
    _ratingsContainer.backgroundColor = [tm isLightSkin]
        ? [UIColor colorWithWhite:0.0 alpha:0.05]
        : [UIColor colorWithWhite:1.0 alpha:0.06];
    [_contentView addSubview:_ratingsContainer];

    NSArray *perfNames = @[CKL(@"Bullet"), CKL(@"Blitz"), CKL(@"Rapid"), CKL(@"Classical")];
    NSMutableArray *valLabels = [NSMutableArray arrayWithCapacity:perfNames.count];
    for (NSInteger i = 0; i < (NSInteger)perfNames.count; ++i) {
        UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectZero];
        hdr.backgroundColor = [UIColor clearColor];
        hdr.textAlignment = NSTextAlignmentCenter;
        hdr.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:9.5];
        hdr.textColor = [tm secondaryTextColor];
        hdr.text = perfNames[i];
        hdr.tag = 100 + i;
        [_ratingsContainer addSubview:hdr];

        UILabel *val = [[UILabel alloc] initWithFrame:CGRectZero];
        val.backgroundColor = [UIColor clearColor];
        val.textAlignment = NSTextAlignmentCenter;
        val.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.5];
        val.textColor = [tm primaryTextColor];
        val.text = @"—";
        val.tag = 200 + i;
        [_ratingsContainer addSubview:val];
        [valLabels addObject:val];
    }
    _ratingValueLabels = valLabels;

    _divider1 = [[UIView alloc] initWithFrame:CGRectZero];
    _divider1.backgroundColor = [[tm cardBorderColor] colorWithAlphaComponent:0.6];
    [_contentView addSubview:_divider1];

    _gamesTitleLabel = [self makeStatTitleLabel:CKL(@"Games")];
    _gamesValueLabel = [self makeStatValueLabel:@"—"];
    _playTimeTitleLabel = [self makeStatTitleLabel:CKL(@"Time played")];
    _playTimeValueLabel = [self makeStatValueLabel:@"—"];
    _joinedTitleLabel = [self makeStatTitleLabel:CKL(@"Joined")];
    _joinedValueLabel = [self makeStatValueLabel:@"—"];

    [_contentView addSubview:_gamesTitleLabel];
    [_contentView addSubview:_gamesValueLabel];
    [_contentView addSubview:_playTimeTitleLabel];
    [_contentView addSubview:_playTimeValueLabel];
    [_contentView addSubview:_joinedTitleLabel];
    [_contentView addSubview:_joinedValueLabel];

    _divider2 = [[UIView alloc] initWithFrame:CGRectZero];
    _divider2.backgroundColor = [[tm cardBorderColor] colorWithAlphaComponent:0.6];
    [_contentView addSubview:_divider2];

    _moreBtn = [CKBrassButton buttonWithTitle:@"•••" style:CKButtonStyleWalnut];
    _moreBtn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.5];
    [_moreBtn addTarget:self action:@selector(moreTapped) forControlEvents:UIControlEventTouchUpInside];
    [_contentView addSubview:_moreBtn];

    if ([self canShowSocialActions]) {
        _followBtn = [CKBrassButton buttonWithTitle:CKL(@"Follow") style:CKButtonStyleWalnut];
        _followBtn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.0];
        [_followBtn addTarget:self action:@selector(followTapped) forControlEvents:UIControlEventTouchUpInside];
        [_contentView addSubview:_followBtn];

        _challengeBtn = [CKBrassButton buttonWithTitle:CKL(@"Challenge") style:CKButtonStyleBrass];
        _challengeBtn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.0];
        [_challengeBtn addTarget:self action:@selector(challengeTapped) forControlEvents:UIControlEventTouchUpInside];
        [_contentView addSubview:_challengeBtn];
    } else {
        _challengeBtn = [CKBrassButton buttonWithTitle:CKL(@"Open on Lichess") style:CKButtonStyleWalnut];
        _challengeBtn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:12.0];
        [_challengeBtn addTarget:self action:@selector(openOnLichessTapped) forControlEvents:UIControlEventTouchUpInside];
        [_contentView addSubview:_challengeBtn];
    }
}

- (UILabel *)makeStatTitleLabel:(NSString *)text {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectZero];
    l.backgroundColor = [UIColor clearColor];
    l.font = [UIFont fontWithName:@"HelveticaNeue" size:11.5];
    l.textColor = [[CKThemeManager sharedManager] secondaryTextColor];
    l.text = text;
    return l;
}

- (UILabel *)makeStatValueLabel:(NSString *)text {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectZero];
    l.backgroundColor = [UIColor clearColor];
    l.font = [UIFont fontWithName:@"HelveticaNeue-Medium" size:11.5];
    l.textColor = [[CKThemeManager sharedManager] primaryTextColor];
    l.textAlignment = NSTextAlignmentRight;
    l.text = text;
    l.adjustsFontSizeToFitWidth = YES;
    l.minimumScaleFactor = 0.8;
    return l;
}

- (void)applyThemeAndInitialHeader {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    _cardView.fillColor = [[tm cardColor] colorWithAlphaComponent:0.98];
    _cardView.borderColor = [tm accentColor];
    [_cardView setNeedsDisplay];

    UIFont *nameFont = [UIFont fontWithName:@"HelveticaNeue-Bold" size:15.0] ?: [UIFont boldSystemFontOfSize:15.0];
    NSMutableAttributedString *attr = [[NSMutableAttributedString alloc] init];
    if (_titleBadge.length > 0) {
        UIColor *tCol = [_titleBadge isEqualToString:@"BOT"]
            ? [UIColor colorWithRed:0.74 green:0.48 blue:0.94 alpha:1.0]
            : [tm accentColor];
        [attr appendAttributedString:[[NSAttributedString alloc] initWithString:[_titleBadge stringByAppendingString:@" "]
                                                                     attributes:@{
                                                                         NSFontAttributeName: nameFont,
                                                                         NSForegroundColorAttributeName: tCol
                                                                     }]];
    }
    [attr appendAttributedString:[[NSAttributedString alloc] initWithString:(_username ?: @"")
                                                                 attributes:@{
                                                                     NSFontAttributeName: nameFont,
                                                                     NSForegroundColorAttributeName: [tm primaryTextColor]
                                                                 }]];
    _nameLabel.attributedText = attr;

    UIImage *flag = [tm flagImageForCountryCode:_flagCode];
    _flagView.image = flag;
    _flagView.hidden = (flag == nil);
    _subHeaderLabel.text = _flagCode.length >= 2 ? _flagCode : CKL(@"Loading profile...");
}

- (void)positionCard {
    CGSize bounds = self.bounds.size;
    CGFloat cardW = MIN(292.0, bounds.width - 20.0);
    CGFloat arrowH = _cardView.arrowHeight;
    CGFloat contentH = 220.0;
    CGFloat cardH = contentH + arrowH;

    CGRect anchorRect = CGRectMake(bounds.width * 0.5 - 40, bounds.height * 0.3, 80, 24);
    if (_anchorView && _anchorView.superview) {
        anchorRect = [self convertRect:_anchorView.bounds fromView:_anchorView];
    }

    BOOL placeBelow = (CGRectGetMaxY(anchorRect) + 6.0 + cardH <= bounds.height - 8.0);
    if (!placeBelow && (CGRectGetMinY(anchorRect) - 6.0 - cardH < 8.0)) {
        // Pick whichever side has more room
        placeBelow = (bounds.height - CGRectGetMaxY(anchorRect)) >= CGRectGetMinY(anchorRect);
    }

    CGFloat anchorMidX = CGRectGetMinX(anchorRect) + MIN(CGRectGetWidth(anchorRect) * 0.35, 70.0);
    CGFloat cardX = floorf(anchorMidX - cardW * 0.35);
    cardX = MAX(10.0, MIN(bounds.width - cardW - 10.0, cardX));

    CGFloat cardY = placeBelow
        ? CGRectGetMaxY(anchorRect) + 4.0
        : CGRectGetMinY(anchorRect) - cardH - 4.0;
    cardY = MAX(8.0, MIN(bounds.height - cardH - 8.0, cardY));

    _cardView.arrowPointsUp = placeBelow;
    _cardView.arrowX = anchorMidX - cardX;
    _cardView.frame = CGRectMake(cardX, cardY, cardW, cardH);
    [_cardView setNeedsDisplay];

    CGFloat topPad = placeBelow ? arrowH : 0.0;
    _contentView.frame = CGRectMake(0, topPad, cardW, contentH);
    [self layoutCardContents];
}

- (void)layoutCardContents {
    CGFloat w = _contentView.bounds.size.width;
    CGFloat pad = 12.0;

    // Header row
    _onlineDot.frame = CGRectMake(pad, 17.0, 9.0, 9.0);
    CGFloat rightEdge = w - pad;
    if (!_spinner.hidden && _spinner.isAnimating) {
        _spinner.frame = CGRectMake(rightEdge - 18.0, 12.0, 18.0, 18.0);
        rightEdge -= 22.0;
    }
    if (!_flagView.hidden) {
        _flagView.frame = CGRectMake(rightEdge - 22.0, 14.0, 22.0, 14.0);
        rightEdge -= 28.0;
    }
    _nameLabel.frame = CGRectMake(pad + 15.0, 11.0, MAX(60.0, rightEdge - (pad + 15.0)), 20.0);
    _subHeaderLabel.frame = CGRectMake(pad + 15.0, 31.0, w - pad * 2.0 - 15.0, 14.0);

    // Ratings strip
    CGFloat ry = 51.0;
    CGFloat rh = 42.0;
    _ratingsContainer.frame = CGRectMake(pad, ry, w - pad * 2.0, rh);
    CGFloat colW = _ratingsContainer.bounds.size.width / 4.0;
    for (NSInteger i = 0; i < 4; ++i) {
        UILabel *hdr = (UILabel *)[_ratingsContainer viewWithTag:100 + i];
        UILabel *val = (UILabel *)[_ratingsContainer viewWithTag:200 + i];
        hdr.frame = CGRectMake(i * colW, 5.0, colW, 13.0);
        val.frame = CGRectMake(i * colW, 19.0, colW, 18.0);
    }

    _divider1.frame = CGRectMake(pad, ry + rh + 8.0, w - pad * 2.0, 1.0);

    // Stats rows
    CGFloat sy = ry + rh + 14.0;
    CGFloat rowH = 18.0;
    CGFloat titleW = 86.0;
    CGFloat valW = w - pad * 2.0 - titleW - 4.0;

    _gamesTitleLabel.frame = CGRectMake(pad, sy, titleW, rowH);
    _gamesValueLabel.frame = CGRectMake(pad + titleW + 4.0, sy, valW, rowH);

    _playTimeTitleLabel.frame = CGRectMake(pad, sy + rowH, titleW, rowH);
    _playTimeValueLabel.frame = CGRectMake(pad + titleW + 4.0, sy + rowH, valW, rowH);

    _joinedTitleLabel.frame = CGRectMake(pad, sy + rowH * 2.0, titleW, rowH);
    _joinedValueLabel.frame = CGRectMake(pad + titleW + 4.0, sy + rowH * 2.0, valW, rowH);

    CGFloat d2Y = sy + rowH * 3.0 + 6.0;
    _divider2.frame = CGRectMake(pad, d2Y, w - pad * 2.0, 1.0);

    // Action buttons row
    CGFloat by = d2Y + 9.0;
    CGFloat bh = 32.0;
    CGFloat gap = 6.0;
    CGFloat moreW = 38.0;
    _moreBtn.frame = CGRectMake(pad, by, moreW, bh);

    if (_followBtn) {
        CGFloat remW = w - pad * 2.0 - moreW - gap * 2.0;
        CGFloat halfW = floorf(remW * 0.5);
        _followBtn.frame = CGRectMake(pad + moreW + gap, by, halfW, bh);
        _challengeBtn.frame = CGRectMake(pad + moreW + gap + halfW + gap, by, remW - halfW, bh);
    } else {
        CGFloat remW = w - pad * 2.0 - moreW - gap;
        _challengeBtn.frame = CGRectMake(pad + moreW + gap, by, remW, bh);
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self positionCard];
}

#pragma mark - Presentation

- (void)presentAnimated {
    _backdropControl.alpha = 0.0;
    _cardView.alpha = 0.0;
    _cardView.transform = CGAffineTransformMakeScale(0.92, 0.92);
    [UIView animateWithDuration:0.16 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.backdropControl.alpha = 1.0;
        self.cardView.alpha = 1.0;
        self.cardView.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)dismissAnimated:(BOOL)animated {
    if (!animated) {
        [self removeFromSuperview];
        return;
    }
    [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
        self.backdropControl.alpha = 0.0;
        self.cardView.alpha = 0.0;
        self.cardView.transform = CGAffineTransformMakeScale(0.94, 0.94);
    } completion:^(BOOL finished) {
        [self removeFromSuperview];
    }];
}

- (void)backdropTapped {
    [self dismissAnimated:YES];
}

#pragma mark - Networking

- (void)fetchProfileData {
    NSString *targetUser = _username;
    __weak typeof(self) weakSelf = self;

    [[CKLichessAPI sharedAPI] getUserProfile:targetUser completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            [s.spinner stopAnimating];
            if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
                [s applyProfileDictionary:(NSDictionary *)jsonObject];
            } else {
                s.subHeaderLabel.text = CKL(@"Profile unavailable");
            }
            [s layoutCardContents];
        });
    }];

    [[CKLichessAPI sharedAPI] getUsersStatus:@[targetUser] completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            if (statusCode == 200 && [jsonObject isKindOfClass:[NSArray class]]) {
                NSArray *arr = (NSArray *)jsonObject;
                if (arr.count > 0 && [arr[0] isKindOfClass:[NSDictionary class]]) {
                    BOOL online = [arr[0][@"online"] boolValue];
                    s.isOnline = online;
                    s.onlineDot.backgroundColor = online
                        ? [UIColor colorWithRed:0.38 green:0.78 blue:0.25 alpha:1.0]
                        : [UIColor colorWithWhite:0.55 alpha:0.55];
                }
            }
        });
    }];
}

- (NSString *)formatGroupedInteger:(long long)n {
    NSNumberFormatter *fmt = [[NSNumberFormatter alloc] init];
    fmt.numberStyle = NSNumberFormatterDecimalStyle;
    return [fmt stringFromNumber:@(n)] ?: [NSString stringWithFormat:@"%lld", n];
}

- (NSString *)formatRelativeJoinedDateMs:(long long)createdAtMs {
    if (createdAtMs <= 0) return @"—";
    NSDate *joined = [NSDate dateWithTimeIntervalSince1970:(double)createdAtMs / 1000.0];
    NSTimeInterval diff = [[NSDate date] timeIntervalSinceDate:joined];
    if (diff < 86400.0) return CKL(@"Today");
    NSInteger days = (NSInteger)(diff / 86400.0);
    if (days < 30) return [NSString stringWithFormat:@"%ld %@", (long)days, CKL(@"days ago")];
    NSInteger months = days / 30;
    if (months < 12) return [NSString stringWithFormat:@"%ld %@", (long)months, (months == 1 ? CKL(@"month ago") : CKL(@"months ago"))];
    NSInteger years = days / 365;
    return [NSString stringWithFormat:@"%ld %@", (long)years, (years == 1 ? CKL(@"year ago") : CKL(@"years ago"))];
}

- (void)applyProfileDictionary:(NSDictionary *)d {
    _profileData = d;
    if ([d[@"username"] isKindOfClass:[NSString class]]) {
        _username = d[@"username"];
    }
    if ([d[@"title"] isKindOfClass:[NSString class]]) {
        _titleBadge = d[@"title"];
    }
    NSDictionary *prof = [d[@"profile"] isKindOfClass:[NSDictionary class]] ? d[@"profile"] : nil;
    NSString *flag = [prof[@"flag"] isKindOfClass:[NSString class]] ? prof[@"flag"] : nil;
    if (flag.length >= 2) {
        _flagCode = flag;
    }
    [self applyThemeAndInitialHeader];

    // Subtitle: location / real name / patron / online status
    NSMutableArray *subParts = [NSMutableArray array];
    NSString *loc = [prof[@"location"] isKindOfClass:[NSString class]] ? [prof[@"location"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] : nil;
    if (loc.length > 0) [subParts addObject:loc];
    else if (_flagCode.length >= 2) [subParts addObject:_flagCode];
    if ([d[@"patron"] boolValue]) [subParts addObject:@"Lichess Patron"];
    _subHeaderLabel.text = subParts.count > 0 ? [subParts componentsJoinedByString:@" · "] : @"lichess.org";

    // Ratings
    NSDictionary *perfs = [d[@"perfs"] isKindOfClass:[NSDictionary class]] ? d[@"perfs"] : nil;
    NSArray *keys = @[@"bullet", @"blitz", @"rapid", @"classical"];
    for (NSInteger i = 0; i < (NSInteger)keys.count && i < (NSInteger)_ratingValueLabels.count; ++i) {
        UILabel *lbl = _ratingValueLabels[i];
        NSDictionary *p = [perfs[keys[i]] isKindOfClass:[NSDictionary class]] ? perfs[keys[i]] : nil;
        NSInteger games = [p[@"games"] integerValue];
        NSInteger rating = [p[@"rating"] integerValue];
        BOOL prov = [p[@"prov"] boolValue];
        if (games > 0 && rating > 0) {
            lbl.text = prov ? [NSString stringWithFormat:@"%ld?", (long)rating] : [NSString stringWithFormat:@"%ld", (long)rating];
        } else {
            lbl.text = @"—";
        }
    }

    // Games count
    NSDictionary *count = [d[@"count"] isKindOfClass:[NSDictionary class]] ? d[@"count"] : nil;
    long long allGames = [count[@"all"] longLongValue];
    long long ratedGames = [count[@"rated"] longLongValue];
    if (allGames > 0) {
        _gamesValueLabel.text = [NSString stringWithFormat:@"%@ (%@ %@)",
                                 [self formatGroupedInteger:allGames],
                                 [self formatGroupedInteger:ratedGames],
                                 CKL(@"rated")];
    } else {
        _gamesValueLabel.text = @"0";
    }

    // Play time
    NSDictionary *playTime = [d[@"playTime"] isKindOfClass:[NSDictionary class]] ? d[@"playTime"] : nil;
    long long totalSec = [playTime[@"total"] longLongValue];
    if (totalSec >= 3600) {
        long long hrs = totalSec / 3600;
        _playTimeValueLabel.text = [NSString stringWithFormat:@"%@ %@", [self formatGroupedInteger:hrs], CKL(@"hours")];
    } else if (totalSec >= 60) {
        _playTimeValueLabel.text = [NSString stringWithFormat:@"%lld %@", totalSec / 60, CKL(@"mins")];
    } else {
        _playTimeValueLabel.text = @"0";
    }

    // Joined date
    long long createdAt = [d[@"createdAt"] longLongValue];
    _joinedValueLabel.text = [self formatRelativeJoinedDateMs:createdAt];

    // Follow state
    if (_followBtn && [d[@"following"] isKindOfClass:[NSNumber class]]) {
        _isFollowing = [d[@"following"] boolValue];
        [_followBtn setTitle:(_isFollowing ? CKL(@"Following") : CKL(@"Follow")) forState:UIControlStateNormal];
    }
}

#pragma mark - Actions

- (void)followTapped {
    if (_followInFlight || _username.length == 0) return;
    _followInFlight = YES;
    BOOL targetFollow = !_isFollowing;
    [_followBtn setTitle:@"..." forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    CKJSONCompletion done = ^(NSInteger statusCode, id jsonObject, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            s.followInFlight = NO;
            if (statusCode >= 200 && statusCode < 300) {
                s.isFollowing = targetFollow;
                [s.followBtn setTitle:(s.isFollowing ? CKL(@"Following") : CKL(@"Follow")) forState:UIControlStateNormal];
            } else {
                [s.followBtn setTitle:(s.isFollowing ? CKL(@"Following") : CKL(@"Follow")) forState:UIControlStateNormal];
                NSString *msg = (statusCode == 403)
                    ? CKL(@"Your token does not include Follow permission. Sign in again to enable Follow.")
                    : (error.localizedDescription ?: CKL(@"Could not update follow status."));
                [CKAlert showAlertWithTitle:CKL(@"Follow")
                                    message:msg
                                cancelTitle:CKL(@"OK")
                               confirmTitle:nil
                                 completion:nil];
            }
        });
    };
    if (targetFollow) {
        [[CKLichessAPI sharedAPI] followUser:_username completion:done];
    } else {
        [[CKLichessAPI sharedAPI] unfollowUser:_username completion:done];
    }
}

- (void)challengeTapped {
    NSString *target = _username;
    UIView *hostView = self.superview ?: self;
    [self dismissAnimated:YES];

    NSArray *labels = @[@"Bullet 1+0", @"Blitz 3+2", @"Blitz 5+0", @"Rapid 10+0", @"Rapid 15+10"];
    NSArray *limits = @[@60, @180, @300, @600, @900];
    NSArray *incs   = @[@0,  @2,   @0,   @0,   @10];

    [CKAlert showActionSheetWithTitle:[NSString stringWithFormat:@"%@ %@", CKL(@"Challenge"), target]
                               inView:hostView
                          cancelTitle:CKL(@"Cancel")
                     destructiveTitle:nil
                          otherTitles:labels
                           completion:^(NSInteger buttonIndex, BOOL isCancel, BOOL isDestructive) {
        if (isCancel || buttonIndex < 0 || buttonIndex >= (NSInteger)limits.count) return;
        NSInteger lim = [limits[buttonIndex] integerValue];
        NSInteger inc = [incs[buttonIndex] integerValue];
        [[CKLichessAPI sharedAPI] challengeUser:target
                                          rated:NO
                                        timeSec:lim
                                      increment:inc
                                           days:0
                                          color:@"random"
                                        variant:@"standard"
                                     completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (statusCode >= 200 && statusCode < 300) {
                    [CKAlert showAlertWithTitle:CKL(@"Challenge Sent")
                                        message:[NSString stringWithFormat:@"%@ %@ (%@).", CKL(@"Challenge sent to"), target, labels[buttonIndex]]
                                    cancelTitle:CKL(@"OK")
                                   confirmTitle:nil
                                     completion:nil];
                } else {
                    [CKAlert showAlertWithTitle:CKL(@"Challenge Failed")
                                        message:error.localizedDescription ?: CKL(@"Player may not accept challenges right now.")
                                    cancelTitle:CKL(@"OK")
                                   confirmTitle:nil
                                     completion:nil];
                }
            });
        }];
    }];
}

- (void)openOnLichessTapped {
    NSString *urlStr = [NSString stringWithFormat:@"https://lichess.org/@/%@", _username];
    NSURL *url = [NSURL URLWithString:urlStr];
    [self dismissAnimated:YES];
    if (url) {
        [[UIApplication sharedApplication] openURL:url];
    }
}

- (void)moreTapped {
    NSString *target = _username;
    UIView *hostView = self.superview ?: self;
    [self dismissAnimated:YES];

    [CKAlert showActionSheetWithTitle:target
                               inView:hostView
                          cancelTitle:CKL(@"Cancel")
                     destructiveTitle:nil
                          otherTitles:@[CKL(@"Open on Lichess"), CKL(@"Copy Username")]
                           completion:^(NSInteger buttonIndex, BOOL isCancel, BOOL isDestructive) {
        if (isCancel) return;
        if (buttonIndex == 0) {
            NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"https://lichess.org/@/%@", target]];
            if (url) [[UIApplication sharedApplication] openURL:url];
        } else if (buttonIndex == 1) {
            [UIPasteboard generalPasteboard].string = target;
        }
    }];
}

@end
