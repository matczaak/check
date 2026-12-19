#import "CKClockView.h"
#import "CKThemeManager.h"
#import <QuartzCore/QuartzCore.h>

static UIFont *CKClockMonoFont(CGFloat size) {
    UIFont *f = [UIFont fontWithName:@"Menlo-Bold" size:size];
    if (!f) f = [UIFont fontWithName:@"CourierNewPS-BoldMT" size:size];
    if (!f) f = [UIFont fontWithName:@"Courier-Bold" size:size];
    return f ?: [UIFont boldSystemFontOfSize:size];
}

@interface CKClockView ()
@property (nonatomic, strong) UIView *wellClipView;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) CAGradientLayer *innerTopShadow;
@property (nonatomic, strong) CALayer *bottomCatchLight;
@property (nonatomic, strong) CAGradientLayer *activeBacklight;
@property (nonatomic, assign) BOOL flagged;
@end

@implementation CKClockView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.clipsToBounds = NO;
        self.backgroundColor = [UIColor clearColor];

        _wellClipView = [[UIView alloc] initWithFrame:self.bounds];
        _wellClipView.userInteractionEnabled = NO;
        _wellClipView.clipsToBounds = YES;
        _wellClipView.layer.cornerRadius = 6.0;
        [self addSubview:_wellClipView];

        _activeBacklight = [CAGradientLayer layer];
        _activeBacklight.hidden = YES;
        [_wellClipView.layer addSublayer:_activeBacklight];

        _innerTopShadow = [CAGradientLayer layer];
        _innerTopShadow.colors = @[
            (__bridge id)[UIColor colorWithWhite:0.0 alpha:0.58].CGColor,
            (__bridge id)[UIColor colorWithWhite:0.0 alpha:0.0].CGColor
        ];
        [_wellClipView.layer addSublayer:_innerTopShadow];

        _bottomCatchLight = [CALayer layer];
        _bottomCatchLight.backgroundColor = [UIColor colorWithRed:1.0 green:0.94 blue:0.84 alpha:0.14].CGColor;
        [_wellClipView.layer addSublayer:_bottomCatchLight];

        _timeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _timeLabel.backgroundColor = [UIColor clearColor];
        _timeLabel.textAlignment = NSTextAlignmentCenter;
        _timeLabel.font = CKClockMonoFont(20.0);
        _timeLabel.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.75];
        _timeLabel.shadowOffset = CGSizeMake(0, -1);
        _timeLabel.adjustsFontSizeToFitWidth = YES;
        _timeLabel.minimumScaleFactor = 0.6;
        [_wellClipView addSubview:_timeLabel];

        _remainingSeconds = 0;
        [self updateText];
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

- (void)setRemainingSeconds:(double)remainingSeconds {
    double old = _remainingSeconds;
    _remainingSeconds = MAX(0.0, remainingSeconds);
    if (_remainingSeconds > 0.0) {
        _flagged = NO;
    } else if (old > 0.0 && old < 5.0) {
        _flagged = YES;
    } else {
        _flagged = NO;
    }
    [self updateText];

    BOOL wasLow = (old > 0.0 && old < 20.0);
    BOOL isLow = (_remainingSeconds > 0.0 && _remainingSeconds < 20.0);
    if (wasLow != isLow) {
        [self applyTheme];
    }
}

- (void)setActive:(BOOL)active {
    if (_active == active) return;
    _active = active;
    [self updateText];
    [self applyTheme];
}

- (void)setCompactMode:(BOOL)compactMode {
    if (_compactMode == compactMode) return;
    _compactMode = compactMode;
    _timeLabel.font = CKClockMonoFont(compactMode ? 15.0 : 20.0);
    [self setNeedsLayout];
}

- (void)updateText {
    if (_remainingSeconds <= 0.0 && !self.active) {
        _timeLabel.text = _flagged ? @"00:00" : @"--:--";
        return;
    }
    if (_remainingSeconds < 20.0 && _remainingSeconds > 0.0) {
        int sec = (int)_remainingSeconds;
        int tenths = (int)((_remainingSeconds - sec) * 10.0);
        _timeLabel.text = [NSString stringWithFormat:@"0:%02d.%d", sec, tenths];
    } else {
        int total = (int)ceil(_remainingSeconds);
        int hrs = total / 3600;
        int mins = (total % 3600) / 60;
        int secs = total % 60;
        if (hrs > 0) {
            _timeLabel.text = [NSString stringWithFormat:@"%d:%02d:%02d", hrs, mins, secs];
        } else {
            _timeLabel.text = [NSString stringWithFormat:@"%02d:%02d", mins, secs];
        }
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _wellClipView.frame = self.bounds;
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    _timeLabel.frame = CGRectInset(_wellClipView.bounds, 6, 2);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _activeBacklight.frame = _wellClipView.bounds;
    _innerTopShadow.frame = CGRectMake(0, 0, w, MIN(6.0, h * 0.28));
    _bottomCatchLight.frame = CGRectMake(2, MAX(0, h - 0.5), MAX(0, w - 4), 0.5);
    [CATransaction commit];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL isLow = (_remainingSeconds > 0.0 && _remainingSeconds < 20.0);
    if (self.active) {
        UIColor *glowCol = isLow ? [tm clockLowTimeColor] : [tm clockActiveBorderColor];
        _wellClipView.backgroundColor = isLow
            ? [UIColor colorWithRed:0x4E/255.0 green:0x17/255.0 blue:0x12/255.0 alpha:1.0]
            : [UIColor colorWithRed:0x2B/255.0 green:0x1C/255.0 blue:0x11/255.0 alpha:1.0];
        _activeBacklight.hidden = NO;
        _activeBacklight.colors = @[
            (__bridge id)[glowCol colorWithAlphaComponent:0.22].CGColor,
            (__bridge id)[glowCol colorWithAlphaComponent:0.06].CGColor
        ];
        self.layer.shadowColor = glowCol.CGColor;
        self.layer.shadowOffset = CGSizeZero;
        self.layer.shadowRadius = 7.0;
        self.layer.shadowOpacity = 0.55;
        _timeLabel.textColor = [UIColor colorWithRed:0xF5/255.0 green:0xED/255.0 blue:0xE0/255.0 alpha:1.0];
        _timeLabel.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.75];
        _timeLabel.shadowOffset = CGSizeMake(0, -1);
    } else {
        BOOL light = [tm isLightSkin];
        _wellClipView.backgroundColor = light ? [UIColor colorWithWhite:0.0 alpha:0.08] : [UIColor colorWithWhite:0.0 alpha:0.28];
        _activeBacklight.hidden = YES;
        self.layer.shadowOpacity = 0.0;
        self.layer.shadowColor = [UIColor clearColor].CGColor;
        _timeLabel.textColor = [tm secondaryTextColor];
        _timeLabel.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
        _timeLabel.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    }
}

@end
