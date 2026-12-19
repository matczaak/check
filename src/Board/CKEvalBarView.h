#import <UIKit/UIKit.h>

@interface CKEvalBarView : UIView

// White's advantage in centipawns (e.g. +150 = +1.5). Pass isMate=YES with mateIn>0 for White mating.
- (void)setEvaluationCP:(NSInteger)cp isMate:(BOOL)isMate mateIn:(NSInteger)mateIn animated:(BOOL)animated;
@property (nonatomic, assign) BOOL flipped;

@end
