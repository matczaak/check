#import "CKEvalBarView.h"
#import "CKThemeManager.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>

@interface CKEvalBarView ()
@property (nonatomic, strong) UIView *whiteBar;
@property (nonatomic, strong) UILabel *scoreLabel;
@property (nonatomic, assign) CGFloat whiteRatio;
@end

@implementation CKEvalBarView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0x1E/255.0 green:0x19/255.0 blue:0x16/255.0 alpha:1.0];
        self.clipsToBounds = YES;
        self.layer.cornerRadius = 3.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [[CKThemeManager sharedManager] cardBorderColor].CGColor;

        _whiteRatio = 0.5;
        _whiteBar = [[UIView alloc] initWithFrame:CGRectZero];
        _whiteBar.backgroundColor = [UIColor colorWithRed:0xF4/255.0 green:0xEC/255.0 blue:0xE0/255.0 alpha:1.0];
        [self addSubview:_whiteBar];

        _scoreLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _scoreLabel.backgroundColor = [UIColor clearColor];
        UIFont *mono = [UIFont fontWithName:@"Menlo-Bold" size:8.5]
            ?: [UIFont fontWithName:@"CourierNewPS-BoldMT" size:8.5]
            ?: [UIFont boldSystemFontOfSize:8.5];
        _scoreLabel.font = mono;
        _scoreLabel.textAlignment = NSTextAlignmentCenter;
        _scoreLabel.adjustsFontSizeToFitWidth = YES;
        _scoreLabel.minimumScaleFactor = 0.6;
        _scoreLabel.text = @"0.0";
        [self addSubview:_scoreLabel];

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

- (void)applyTheme {
    self.layer.borderColor = [[CKThemeManager sharedManager] cardBorderColor].CGColor;
}

- (void)setFlipped:(BOOL)flipped {
    if (_flipped == flipped) return;
    _flipped = flipped;
    [self setNeedsLayout];
}

- (void)setEvaluationCP:(NSInteger)cp isMate:(BOOL)isMate mateIn:(NSInteger)mateIn animated:(BOOL)animated {
    CGFloat ratio = 0.5;
    NSString *scoreText = @"0.0";
    if (isMate) {
        ratio = (mateIn >= 0) ? 1.0 : 0.0;
        scoreText = [NSString stringWithFormat:@"M%ld", (long)labs(mateIn)];
    } else {
        // Sigmoid mapping for tournament eval bar
        double winProb = 1.0 / (1.0 + exp(-0.004 * (double)cp));
        ratio = MAX(0.04, MIN(0.96, (CGFloat)winProb));
        double pawns = (double)cp / 100.0;
        if (fabs(pawns) >= 20.0) {
            scoreText = [NSString stringWithFormat:@"%.0f", fabs(pawns)];
        } else {
            scoreText = [NSString stringWithFormat:@"%.1f", fabs(pawns)];
        }
    }
    _whiteRatio = ratio;

    void (^updateBlock)(void) = ^{
        self->_scoreLabel.text = scoreText;
        [self layoutBarOnly];
    };
    if (animated) {
        [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:updateBlock completion:nil];
    } else {
        updateBlock();
    }
}

- (void)layoutBarOnly {
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat whiteH = h * _whiteRatio;
    if (self.flipped) {
        _whiteBar.frame = CGRectMake(0, 0, w, whiteH);
    } else {
        _whiteBar.frame = CGRectMake(0, h - whiteH, w, whiteH);
    }

    BOOL whiteWinning = (_whiteRatio >= 0.5);
    UIColor *darkText = [UIColor colorWithRed:0x23/255.0 green:0x17/255.0 blue:0x10/255.0 alpha:1.0];
    BOOL dominantAtTop = (whiteWinning == self.flipped);

    _scoreLabel.textColor = whiteWinning ? darkText : [UIColor whiteColor];
    _scoreLabel.frame = dominantAtTop
        ? CGRectMake(0, 2, w, 12)
        : CGRectMake(0, h - 14, w, 12);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self layoutBarOnly];
}

@end
