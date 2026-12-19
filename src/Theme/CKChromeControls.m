#import "CKChromeControls.h"
#import "CKThemeManager.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static NSMutableDictionary *CKChromeImageCache(void) {
    static NSMutableDictionary *cache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cache = [NSMutableDictionary dictionary];
    });
    return cache;
}

static UIImage *CKMakeBrassButtonImage(CKSkinType skin, CKButtonStyle style, BOOL highlighted) {
    NSString *key = [NSString stringWithFormat:@"btn_%ld_%ld_%d", (long)skin, (long)style, highlighted ? 1 : 0];
    UIImage *cached = CKChromeImageCache()[key];
    if (cached) return cached;

    CKThemeManager *tm = [CKThemeManager sharedManager];
    UIColor *top = nil;
    UIColor *bot = nil;
    CGFloat topSpecAlpha = 0.28;
    if (style == CKButtonStyleBrass) {
        top = [tm accentColor];
        bot = [tm accentDarkColor];
        topSpecAlpha = 0.36;
    } else if (style == CKButtonStyleCrimson) {
        top = [UIColor colorWithRed:0xC9/255.0 green:0x42/255.0 blue:0x32/255.0 alpha:1.0];
        bot = [UIColor colorWithRed:0x8B/255.0 green:0x24/255.0 blue:0x1A/255.0 alpha:1.0];
        topSpecAlpha = 0.28;
    } else {
        top = [tm cardColor];
        bot = [tm railColor];
        topSpecAlpha = [tm isLightSkin] ? 0.55 : 0.14;
    }

    CGSize sz = CGSizeMake(24.0, 40.0);
    CGRect box = CGRectMake(1.5, 1.0, sz.width - 3.0, sz.height - 3.5);
    UIGraphicsBeginImageContextWithOptions(sz, NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    UIBezierPath *rr = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:6.0];

    // Soft baked drop shadow (normal state only)
    if (!highlighted) {
        CGContextSaveGState(ctx);
        CGContextSetShadowWithColor(ctx, CGSizeMake(0, 1.5), 2.0, [UIColor colorWithWhite:0.0 alpha:0.35].CGColor);
        [bot setFill];
        [rr fill];
        CGContextRestoreGState(ctx);
    }

    // Main vertical gradient inside rounded rect
    CGContextSaveGState(ctx);
    [rr addClip];
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    NSArray *colors = @[(__bridge id)top.CGColor, (__bridge id)bot.CGColor];
    CGFloat locs[] = {0.0, 1.0};
    CGGradientRef grad = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)colors, locs);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, CGRectGetMinY(box)), CGPointMake(0, CGRectGetMaxY(box)), 0);
    CGGradientRelease(grad);

    if (highlighted) {
        // Pressed darken + inner top shadow
        [[UIColor colorWithWhite:0.0 alpha:0.12] setFill];
        CGContextFillRect(ctx, box);
        NSArray *inCols = @[
            (__bridge id)[UIColor colorWithWhite:0.0 alpha:0.40].CGColor,
            (__bridge id)[UIColor colorWithWhite:0.0 alpha:0.0].CGColor
        ];
        CGGradientRef inGrad = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)inCols, locs);
        CGContextDrawLinearGradient(ctx, inGrad, CGPointMake(0, CGRectGetMinY(box)), CGPointMake(0, CGRectGetMinY(box) + 8.0), 0);
        CGGradientRelease(inGrad);
    } else {
        // Top specular highlight
        [[UIColor colorWithWhite:1.0 alpha:topSpecAlpha] setFill];
        CGContextFillRect(ctx, CGRectMake(box.origin.x + 1.0, box.origin.y + 0.5, box.size.width - 2.0, 0.5));
    }

    // Bottom dark lip
    [[UIColor colorWithWhite:0.0 alpha:0.35] setFill];
    CGContextFillRect(ctx, CGRectMake(box.origin.x + 1.0, CGRectGetMaxY(box) - 1.0, box.size.width - 2.0, 1.0));
    CGColorSpaceRelease(cs);
    CGContextRestoreGState(ctx);

    // Subtle crisp border on light walnut buttons so they pop against light cards
    if (style == CKButtonStyleWalnut && [tm isLightSkin]) {
        [[tm cardBorderColor] setStroke];
        rr.lineWidth = 0.75;
        [rr stroke];
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    UIImage *resizable = [img resizableImageWithCapInsets:UIEdgeInsetsMake(10.0, 10.0, 12.0, 10.0) resizingMode:UIImageResizingModeStretch];
    CKChromeImageCache()[key] = resizable;
    return resizable;
}

static UIImage *CKMakeLeatherPanelImage(CKSkinType skin, BOOL stitched) {
    NSString *key = [NSString stringWithFormat:@"panel_%ld_%d", (long)skin, stitched ? 1 : 0];
    UIImage *cached = CKChromeImageCache()[key];
    if (cached) return cached;

    CKThemeManager *tm = [CKThemeManager sharedManager];
    CGSize sz = CGSizeMake(32.0, 32.0);
    CGRect box = CGRectMake(2.0, 1.0, sz.width - 4.0, sz.height - 4.0);
    UIGraphicsBeginImageContextWithOptions(sz, NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    UIBezierPath *rr = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:8.0];

    // Soft baked card shadow
    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeMake(0, 1.5), 2.5, [UIColor colorWithWhite:0.0 alpha:[tm isLightSkin] ? 0.16 : 0.36].CGColor);
    [[tm cardColor] setFill];
    [rr fill];
    CGContextRestoreGState(ctx);

    // Top bevel & bottom edge clipped to card
    CGContextSaveGState(ctx);
    [rr addClip];
    [[UIColor colorWithRed:1.0 green:0.96 blue:0.88 alpha:[tm isLightSkin] ? 0.55 : 0.14] setFill];
    CGContextFillRect(ctx, CGRectMake(box.origin.x + 2.0, box.origin.y + 0.5, box.size.width - 4.0, 0.5));
    [[UIColor colorWithWhite:0.0 alpha:[tm isLightSkin] ? 0.10 : 0.40] setFill];
    CGContextFillRect(ctx, CGRectMake(box.origin.x + 2.0, CGRectGetMaxY(box) - 1.0, box.size.width - 4.0, 1.0));
    CGContextRestoreGState(ctx);

    if (stitched) {
        [[tm cardBorderColor] setStroke];
        rr.lineWidth = 1.0;
        [rr stroke];
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    UIImage *resizable = [img resizableImageWithCapInsets:UIEdgeInsetsMake(12.0, 12.0, 14.0, 12.0) resizingMode:UIImageResizingModeStretch];
    CKChromeImageCache()[key] = resizable;
    return resizable;
}

static UIImage *CKMakeRecessedWellImage(CKSkinType skin, CGFloat radius) {
    NSInteger rKey = (NSInteger)round(radius * 2.0);
    NSString *key = [NSString stringWithFormat:@"well_%ld_%ld", (long)skin, (long)rKey];
    UIImage *cached = CKChromeImageCache()[key];
    if (cached) return cached;

    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    CGFloat dim = MAX(24.0, radius * 2.0 + 8.0);
    CGSize sz = CGSizeMake(dim, dim);
    CGRect box = CGRectMake(0, 0, dim, dim);

    UIGraphicsBeginImageContextWithOptions(sz, NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    UIBezierPath *rr = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:radius];
    [rr addClip];

    [(light ? [UIColor colorWithWhite:0.0 alpha:0.06] : [UIColor colorWithWhite:0.0 alpha:0.24]) setFill];
    CGContextFillRect(ctx, box);

    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    NSArray *inCols = @[
        (__bridge id)[UIColor colorWithWhite:0.0 alpha:light ? 0.14 : 0.45].CGColor,
        (__bridge id)[UIColor colorWithWhite:0.0 alpha:0.0].CGColor
    ];
    CGFloat locs[] = {0.0, 1.0};
    CGGradientRef grad = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)inCols, locs);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(0, 6.0), 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(cs);

    [[UIColor colorWithRed:1.0 green:0.96 blue:0.88 alpha:light ? 0.55 : 0.12] setFill];
    CGContextFillRect(ctx, CGRectMake(2.0, dim - 0.5, dim - 4.0, 0.5));

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    CGFloat cap = MAX(6.0, radius + 2.0);
    UIImage *resizable = [img resizableImageWithCapInsets:UIEdgeInsetsMake(cap, cap, cap, cap) resizingMode:UIImageResizingModeStretch];
    CKChromeImageCache()[key] = resizable;
    return resizable;
}

@implementation CKBrassButton

+ (instancetype)buttonWithTitle:(NSString *)title style:(CKButtonStyle)style {
    CKBrassButton *btn = [CKBrassButton buttonWithType:UIButtonTypeCustom];
    btn.brassStyle = style;
    [btn setTitle:title forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:14.0];
    btn.titleLabel.adjustsFontSizeToFitWidth = YES;
    btn.titleLabel.minimumScaleFactor = 0.72;
    btn.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    btn.contentEdgeInsets = UIEdgeInsetsMake(0, 8, 2, 8);
    btn.adjustsImageWhenHighlighted = NO;
    [btn applyTheme];
    return btn;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:14.0];
        self.contentEdgeInsets = UIEdgeInsetsMake(0, 8, 2, 8);
        self.adjustsImageWhenHighlighted = NO;
        [self applyTheme];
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

- (void)setBrassStyle:(CKButtonStyle)brassStyle {
    _brassStyle = brassStyle;
    [self applyTheme];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.titleEdgeInsets = highlighted ? UIEdgeInsetsMake(1.0, 0.0, -1.0, 0.0) : UIEdgeInsetsZero;
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    CGRect b = self.bounds;
    CGFloat dx = (b.size.width < 44.0) ? -(44.0 - b.size.width) * 0.5 : 0.0;
    CGFloat dy = (b.size.height < 44.0) ? -(44.0 - b.size.height) * 0.5 : 0.0;
    if (dx < 0.0 || dy < 0.0) {
        return CGRectContainsPoint(CGRectInset(b, dx, dy), point);
    }
    return [super pointInside:point withEvent:event];
}

- (void)setTitleColors:(UIColor *)color shadowColor:(UIColor *)shadowColor {
    UIColor *disabled = [color colorWithAlphaComponent:0.55];
    [self setTitleColor:color forState:UIControlStateNormal];
    [self setTitleColor:color forState:UIControlStateHighlighted];
    [self setTitleColor:disabled forState:UIControlStateDisabled];
    [self setTitleShadowColor:shadowColor forState:UIControlStateNormal];
    [self setTitleShadowColor:shadowColor forState:UIControlStateHighlighted];
    [self setTitleShadowColor:shadowColor forState:UIControlStateDisabled];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    [self setBackgroundImage:CKMakeBrassButtonImage(tm.skin, _brassStyle, NO) forState:UIControlStateNormal];
    [self setBackgroundImage:CKMakeBrassButtonImage(tm.skin, _brassStyle, YES) forState:UIControlStateHighlighted];

    if (_brassStyle == CKButtonStyleBrass) {
        BOOL lightText = [tm isAccentTextLight];
        self.titleLabel.shadowOffset = CGSizeMake(0, lightText ? -1.0 : 1.0);
        [self setTitleColors:[tm accentTextColor]
                 shadowColor:lightText ? [UIColor colorWithWhite:0 alpha:0.55] : [UIColor colorWithWhite:1 alpha:0.35]];
    } else if (_brassStyle == CKButtonStyleCrimson) {
        self.titleLabel.shadowOffset = CGSizeMake(0, -1.0);
        [self setTitleColors:[UIColor colorWithRed:0xF5/255.0 green:0xED/255.0 blue:0xE0/255.0 alpha:1.0]
                 shadowColor:[UIColor colorWithWhite:0 alpha:0.70]];
    } else {
        BOOL lightSurface = [tm isLightSkin];
        self.titleLabel.shadowOffset = CGSizeMake(0, lightSurface ? 1.0 : -1.0);
        [self setTitleColors:[tm primaryTextColor]
                 shadowColor:lightSurface ? [UIColor colorWithWhite:1 alpha:0.65] : [UIColor colorWithWhite:0 alpha:0.75]];
    }
}

@end

#pragma mark - CKLeatherPanel

@interface CKLeatherPanel ()
@property (nonatomic, strong) UIImageView *bgImageView;
@property (nonatomic, assign) NSInteger appliedSkin;
@end

@implementation CKLeatherPanel

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _stitchedBorder = YES;
        _appliedSkin = -1;
        self.backgroundColor = [UIColor clearColor];

        _bgImageView = [[UIImageView alloc] initWithFrame:self.bounds];
        _bgImageView.userInteractionEnabled = NO;
        [self insertSubview:_bgImageView atIndex:0];

        [self applyTheme];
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

- (void)setStitchedBorder:(BOOL)stitchedBorder {
    if (_stitchedBorder == stitchedBorder) return;
    _stitchedBorder = stitchedBorder;
    _appliedSkin = -1;
    [self applyTheme];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _bgImageView.frame = CGRectMake(-2.0, -1.0, self.bounds.size.width + 4.0, self.bounds.size.height + 4.0);
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    if (_appliedSkin == (NSInteger)tm.skin) return;
    _appliedSkin = (NSInteger)tm.skin;
    _bgImageView.image = CKMakeLeatherPanelImage(tm.skin, _stitchedBorder);
}

@end

#pragma mark - CKRecessedWellView

@interface CKRecessedWellView ()
@property (nonatomic, strong) UIImageView *bgImageView;
@end

@implementation CKRecessedWellView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _cornerRadius = 6.0;
        self.backgroundColor = [UIColor clearColor];

        _bgImageView = [[UIImageView alloc] initWithFrame:self.bounds];
        _bgImageView.userInteractionEnabled = NO;
        [self insertSubview:_bgImageView atIndex:0];

        [self applyTheme];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:CKThemeDidChangeNotification object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setCornerRadius:(CGFloat)cornerRadius {
    _cornerRadius = cornerRadius;
    [self applyTheme];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _bgImageView.frame = self.bounds;
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    _bgImageView.image = CKMakeRecessedWellImage(tm.skin, _cornerRadius);
}

@end

#pragma mark - CKTaperedDividerView

@implementation CKTaperedDividerView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(setNeedsDisplay) name:CKThemeDidChangeNotification object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGFloat w = rect.size.width;
    CGFloat h = rect.size.height;
    if (w <= 0 || h <= 0) return;

    BOOL light = [[CKThemeManager sharedManager] isLightSkin];
    CGFloat grooveAlpha = light ? 0.22 : 0.62;
    CGFloat highlightAlpha = light ? 0.45 : 0.11;
    CGFloat topH = MAX(0.5, h * 0.5);
    CGFloat botH = MAX(0.5, h - topH);

    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGFloat locs[] = {0.0, 0.14, 0.86, 1.0};

    // Top dark groove
    CGFloat darkComps[] = {
        0.0, 0.0, 0.0, 0.0,
        0.0, 0.0, 0.0, grooveAlpha,
        0.0, 0.0, 0.0, grooveAlpha,
        0.0, 0.0, 0.0, 0.0
    };
    CGGradientRef gDark = CGGradientCreateWithColorComponents(cs, darkComps, locs, 4);
    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, CGRectMake(0, 0, w, topH));
    CGContextDrawLinearGradient(ctx, gDark, CGPointMake(0, 0), CGPointMake(w, 0), 0);
    CGContextRestoreGState(ctx);
    CGGradientRelease(gDark);

    // Bottom warm highlight
    CGFloat lightComps[] = {
        1.0, 0.95, 0.86, 0.0,
        1.0, 0.95, 0.86, highlightAlpha,
        1.0, 0.95, 0.86, highlightAlpha,
        1.0, 0.95, 0.86, 0.0
    };
    CGGradientRef gLight = CGGradientCreateWithColorComponents(cs, lightComps, locs, 4);
    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, CGRectMake(0, topH, w, botH));
    CGContextDrawLinearGradient(ctx, gLight, CGPointMake(0, 0), CGPointMake(w, 0), 0);
    CGContextRestoreGState(ctx);
    CGGradientRelease(gLight);
    CGColorSpaceRelease(cs);
}

@end

#pragma mark - CKPopoverBackgroundView

@interface CKPopoverBackgroundView () {
    CGFloat _arrowOffset;
    UIPopoverArrowDirection _arrowDirection;
}
@property (nonatomic, strong) UIView *bgView;
@property (nonatomic, strong) UIImageView *arrowView;
@end

@implementation CKPopoverBackgroundView

+ (CGFloat)arrowBase { return 24.0; }
+ (CGFloat)arrowHeight { return 12.0; }
+ (UIEdgeInsets)contentViewInsets { return UIEdgeInsetsMake(6, 6, 6, 6); }

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _bgView = [[UIView alloc] initWithFrame:CGRectZero];
        _bgView.backgroundColor = [UIColor colorWithRed:0x26/255.0 green:0x19/255.0 blue:0x12/255.0 alpha:0.98];
        _bgView.layer.cornerRadius = 8.0;
        _bgView.layer.borderWidth = 0.5;
        _bgView.layer.borderColor = [UIColor colorWithRed:0xC8/255.0 green:0x9B/255.0 blue:0x54/255.0 alpha:0.45].CGColor;
        _bgView.layer.shadowColor = [UIColor blackColor].CGColor;
        _bgView.layer.shadowOffset = CGSizeMake(0, 4);
        _bgView.layer.shadowRadius = 10.0;
        _bgView.layer.shadowOpacity = 0.65;
        [self addSubview:_bgView];

        _arrowView = [[UIImageView alloc] initWithFrame:CGRectZero];
        [self addSubview:_arrowView];
    }
    return self;
}

- (CGFloat)arrowOffset { return _arrowOffset; }
- (void)setArrowOffset:(CGFloat)arrowOffset {
    _arrowOffset = arrowOffset;
    [self setNeedsLayout];
}

- (UIPopoverArrowDirection)arrowDirection { return _arrowDirection; }
- (void)setArrowDirection:(UIPopoverArrowDirection)arrowDirection {
    _arrowDirection = arrowDirection;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat ah = [[self class] arrowHeight];
    CGFloat ab = [[self class] arrowBase];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGRect box = self.bounds;
    CGRect arrowFrame = CGRectZero;

    if (_arrowDirection == UIPopoverArrowDirectionUp) {
        box.origin.y += ah;
        box.size.height -= ah;
        CGFloat x = MIN(MAX(8.0, w * 0.5 - ab * 0.5 + _arrowOffset), MAX(8.0, w - ab - 8.0));
        arrowFrame = CGRectMake(x, 0, ab, ah);
    } else if (_arrowDirection == UIPopoverArrowDirectionDown) {
        box.size.height -= ah;
        CGFloat x = MIN(MAX(8.0, w * 0.5 - ab * 0.5 + _arrowOffset), MAX(8.0, w - ab - 8.0));
        arrowFrame = CGRectMake(x, h - ah, ab, ah);
    } else if (_arrowDirection == UIPopoverArrowDirectionLeft) {
        box.origin.x += ah;
        box.size.width -= ah;
        CGFloat y = MIN(MAX(8.0, h * 0.5 - ab * 0.5 + _arrowOffset), MAX(8.0, h - ab - 8.0));
        arrowFrame = CGRectMake(0, y, ah, ab);
    } else if (_arrowDirection == UIPopoverArrowDirectionRight) {
        box.size.width -= ah;
        CGFloat y = MIN(MAX(8.0, h * 0.5 - ab * 0.5 + _arrowOffset), MAX(8.0, h - ab - 8.0));
        arrowFrame = CGRectMake(w - ah, y, ah, ab);
    }
    _bgView.frame = box;

    if (arrowFrame.size.width > 0 && arrowFrame.size.height > 0) {
        UIGraphicsBeginImageContextWithOptions(arrowFrame.size, NO, 0.0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        CGFloat aw = arrowFrame.size.width;
        CGFloat aht = arrowFrame.size.height;
        if (_arrowDirection == UIPopoverArrowDirectionUp) {
            CGContextMoveToPoint(ctx, 0, aht);
            CGContextAddLineToPoint(ctx, aw * 0.5, 0);
            CGContextAddLineToPoint(ctx, aw, aht);
        } else if (_arrowDirection == UIPopoverArrowDirectionDown) {
            CGContextMoveToPoint(ctx, 0, 0);
            CGContextAddLineToPoint(ctx, aw, 0);
            CGContextAddLineToPoint(ctx, aw * 0.5, aht);
        } else if (_arrowDirection == UIPopoverArrowDirectionLeft) {
            CGContextMoveToPoint(ctx, aw, 0);
            CGContextAddLineToPoint(ctx, 0, aht * 0.5);
            CGContextAddLineToPoint(ctx, aw, aht);
        } else {
            CGContextMoveToPoint(ctx, 0, 0);
            CGContextAddLineToPoint(ctx, aw, aht * 0.5);
            CGContextAddLineToPoint(ctx, 0, aht);
        }
        CGContextClosePath(ctx);
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:0x26/255.0 green:0x19/255.0 blue:0x12/255.0 alpha:0.98].CGColor);
        CGContextFillPath(ctx);
        _arrowView.image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        _arrowView.frame = arrowFrame;
        _arrowView.hidden = NO;
    } else {
        _arrowView.hidden = YES;
    }
}

@end

#pragma mark - CKNavHeaderBar

@interface CKNavHeaderBar ()
@property (nonatomic, strong) CAGradientLayer *bgGrad;
@property (nonatomic, strong) CALayer *bottomBorder;
@end

@implementation CKNavHeaderBar

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _bgGrad = [CAGradientLayer layer];
        [self.layer insertSublayer:_bgGrad atIndex:0];

        _bottomBorder = [CALayer layer];
        [self.layer addSublayer:_bottomBorder];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.backgroundColor = [UIColor clearColor];
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:19.0];
        [self addSubview:_titleLabel];

        [self applyTheme];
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

- (void)setTitle:(NSString *)title {
    _titleLabel.text = title;
}

- (void)setLeftButton:(UIButton *)leftButton {
    [_leftButton removeFromSuperview];
    _leftButton = leftButton;
    if (leftButton) [self addSubview:leftButton];
    [self setNeedsLayout];
}

- (void)setRightButton:(UIButton *)rightButton {
    [_rightButton removeFromSuperview];
    _rightButton = rightButton;
    if (rightButton) [self addSubview:rightButton];
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _bgGrad.frame = self.bounds;
    _bottomBorder.frame = CGRectMake(0, h - 1, w, 1);
    [CATransaction commit];

    CGFloat sidePad = 8.0;
    if (_leftButton) {
        CGFloat bw = MAX(44.0, _leftButton.bounds.size.width);
        CGFloat bh = 30.0;
        _leftButton.frame = CGRectMake(sidePad, (h - bh) * 0.5, bw, bh);
    }
    if (_rightButton) {
        CGFloat bw = MAX(44.0, _rightButton.bounds.size.width);
        CGFloat bh = 30.0;
        _rightButton.frame = CGRectMake(w - sidePad - bw, (h - bh) * 0.5, bw, bh);
    }
    _titleLabel.frame = CGRectMake(64, 0, MAX(0, w - 128), h);
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    _bgGrad.colors = @[(__bridge id)[tm cardColor].CGColor, (__bridge id)[tm railColor].CGColor];
    _bottomBorder.backgroundColor = [tm cardBorderColor].CGColor;
    _titleLabel.textColor = [tm primaryTextColor];
    BOOL light = [tm isLightSkin];
    _titleLabel.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.6];
    _titleLabel.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
}

@end

#pragma mark - CKAlert (iOS 6 UIAlertView / UIActionSheet helpers)

static char kCKAlertDelegateKey;

@interface CKAlertProxy : NSObject <UIAlertViewDelegate, UIActionSheetDelegate>
@property (nonatomic, copy) void (^alertCompletion)(BOOL confirmed);
@property (nonatomic, copy) void (^inputCompletion)(BOOL confirmed, NSString *text);
@property (nonatomic, copy) void (^sheetCompletion)(NSInteger idx, BOOL isCancel, BOOL isDestructive);
@end

@implementation CKAlertProxy

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    BOOL confirmed = (buttonIndex != alertView.cancelButtonIndex);
    void (^alertBlock)(BOOL) = self.alertCompletion;
    void (^inputBlock)(BOOL, NSString *) = self.inputCompletion;
    NSString *text = inputBlock ? ([alertView textFieldAtIndex:0].text ?: @"") : nil;
    objc_setAssociatedObject(alertView, &kCKAlertDelegateKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (alertBlock) {
        alertBlock(confirmed);
    } else if (inputBlock) {
        inputBlock(confirmed, text);
    }
}

- (void)alertViewCancel:(UIAlertView *)alertView {
    [self alertView:alertView clickedButtonAtIndex:alertView.cancelButtonIndex];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
    void (^sheetBlock)(NSInteger, BOOL, BOOL) = self.sheetCompletion;
    BOOL isCancel = (buttonIndex == actionSheet.cancelButtonIndex);
    BOOL isDestructive = (buttonIndex == actionSheet.destructiveButtonIndex);
    objc_setAssociatedObject(actionSheet, &kCKAlertDelegateKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (sheetBlock) {
        sheetBlock(buttonIndex, isCancel, isDestructive);
    }
}

- (void)actionSheetCancel:(UIActionSheet *)actionSheet {
    [self actionSheet:actionSheet clickedButtonAtIndex:actionSheet.cancelButtonIndex];
}

@end

@implementation CKAlert

+ (void)showAlertWithTitle:(NSString *)title
                   message:(NSString *)message
               cancelTitle:(NSString *)cancelTitle
              confirmTitle:(NSString *)confirmTitle
                completion:(void (^)(BOOL confirmed))completion {
    CKAlertProxy *proxy = [[CKAlertProxy alloc] init];
    proxy.alertCompletion = completion;
    NSString *otherTitle = confirmTitle ?: (cancelTitle ? nil : @"OK");
    UIAlertView *av = [[UIAlertView alloc] initWithTitle:title
                                                 message:message
                                                delegate:proxy
                                       cancelButtonTitle:cancelTitle
                                       otherButtonTitles:otherTitle, nil];
    if (!cancelTitle) {
        av.cancelButtonIndex = -1;
    }
    objc_setAssociatedObject(av, &kCKAlertDelegateKey, proxy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [av show];
}

+ (void)showTextInputWithTitle:(NSString *)title
                       message:(NSString *)message
                   placeholder:(NSString *)placeholder
                   cancelTitle:(NSString *)cancelTitle
                  confirmTitle:(NSString *)confirmTitle
                    completion:(void (^)(BOOL confirmed, NSString *text))completion {
    CKAlertProxy *proxy = [[CKAlertProxy alloc] init];
    proxy.inputCompletion = completion;
    UIAlertView *av = [[UIAlertView alloc] initWithTitle:title
                                                 message:message
                                                delegate:proxy
                                       cancelButtonTitle:cancelTitle ?: @"Cancel"
                                       otherButtonTitles:confirmTitle ?: @"OK", nil];
    av.alertViewStyle = UIAlertViewStylePlainTextInput;
    [av textFieldAtIndex:0].placeholder = placeholder;
    objc_setAssociatedObject(av, &kCKAlertDelegateKey, proxy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [av show];
}

+ (void)showActionSheetWithTitle:(NSString *)title
                          inView:(UIView *)view
                     cancelTitle:(NSString *)cancelTitle
                destructiveTitle:(NSString *)destructiveTitle
                    otherTitles:(NSArray *)otherTitles
                      completion:(void (^)(NSInteger buttonIndex, BOOL isCancel, BOOL isDestructive))completion {
    CKAlertProxy *proxy = [[CKAlertProxy alloc] init];
    proxy.sheetCompletion = completion;
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:title
                                                       delegate:proxy
                                              cancelButtonTitle:nil
                                         destructiveButtonTitle:destructiveTitle
                                              otherButtonTitles:nil];
    for (NSString *t in otherTitles) {
        [sheet addButtonWithTitle:t];
    }
    if (cancelTitle) {
        sheet.cancelButtonIndex = [sheet addButtonWithTitle:cancelTitle];
    }
    objc_setAssociatedObject(sheet, &kCKAlertDelegateKey, proxy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [sheet showInView:view];
}

@end
