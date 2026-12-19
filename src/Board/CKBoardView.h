#import <UIKit/UIKit.h>
#import "CKChessBridge.h"
#import "CKAnnotationLayer.h"

@class CKBoardView;

@protocol CKBoardViewDelegate <NSObject>
@optional
- (void)boardView:(CKBoardView *)boardView didAttemptMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar;
- (void)boardView:(CKBoardView *)boardView didQueuePremoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar;
- (void)boardViewDidClearPremove:(CKBoardView *)boardView;
- (void)boardView:(CKBoardView *)boardView didTapSquare:(NSInteger)square;
@end

@interface CKBoardView : UIView

@property (nonatomic, weak) id<CKBoardViewDelegate> delegate;
@property (nonatomic, strong) CKChessPosition *position;
@property (nonatomic, assign) BOOL flipped;
@property (nonatomic, assign) BOOL interactive;
@property (nonatomic, assign) NSInteger allowedColor; // -1 = both, 0 = white, 1 = black
@property (nonatomic, assign) BOOL allowPremoves;
@property (nonatomic, assign) BOOL tabletopFlipBlackPieces;
@property (nonatomic, assign) BOOL arrowDrawingMode;
@property (nonatomic, assign) CKAnnotationColor arrowColor;
@property (nonatomic, assign) BOOL hideCoordinatesOverride;
@property (nonatomic, assign) BOOL forcePromotionPicker;

@property (nonatomic, assign) NSInteger lastMoveFrom; // -1 if none
@property (nonatomic, assign) NSInteger lastMoveTo;   // -1 if none
@property (nonatomic, assign) NSInteger premoveFrom;  // -1 if none
@property (nonatomic, assign) NSInteger premoveTo;    // -1 if none
@property (nonatomic, copy) NSString *premovePromo;
@property (nonatomic, copy) NSArray *moveList;        // NSArray of NSString * SAN/UCI moves

- (void)setPosition:(CKChessPosition *)position animated:(BOOL)animated;
- (void)reloadPositionAnimated:(BOOL)animated;
- (void)selectSquareForPreview:(NSInteger)sq;
- (void)setLastMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq;
- (void)clearPremove;
- (void)takebackLastMove;
- (void)resetPositionHistory;
- (void)setAnnotations:(NSArray *)annotations;
- (void)clearAnnotations;
- (void)applyTheme;

@end
