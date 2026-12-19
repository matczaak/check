#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

typedef NS_ENUM(NSInteger, CKAnnotationColor) {
    CKAnnotationGreen = 0,
    CKAnnotationAmber = 1,
    CKAnnotationRed = 2,
    CKAnnotationBlue = 3
};

@interface CKBoardAnnotation : NSObject
@property (nonatomic, assign) NSInteger fromSquare;
@property (nonatomic, assign) NSInteger toSquare; // same as fromSquare -> circle; different -> arrow
@property (nonatomic, assign) CKAnnotationColor color;
+ (instancetype)arrowFrom:(NSInteger)fromSq to:(NSInteger)toSq color:(CKAnnotationColor)color;
+ (instancetype)circleAt:(NSInteger)sq color:(CKAnnotationColor)color;
@end

@interface CKAnnotationLayer : CALayer
@property (nonatomic, assign) BOOL flipped;
@property (nonatomic, assign) NSInteger dragHaloSquare; // -1 if none
@property (nonatomic, strong) NSArray *annotations; // NSArray<CKBoardAnnotation *>
- (void)redraw;
- (void)removeAnnotation:(CKBoardAnnotation *)annotation;
- (void)removeAllAnnotations;
@end
