#import "CKAnnotationLayer.h"
#import "CKThemeManager.h"

@implementation CKBoardAnnotation

+ (instancetype)arrowFrom:(NSInteger)fromSq to:(NSInteger)toSq color:(CKAnnotationColor)color {
    CKBoardAnnotation *a = [[CKBoardAnnotation alloc] init];
    a.fromSquare = fromSq;
    a.toSquare = toSq;
    a.color = color;
    return a;
}

+ (instancetype)circleAt:(NSInteger)sq color:(CKAnnotationColor)color {
    return [self arrowFrom:sq to:sq color:color];
}

@end

@implementation CKAnnotationLayer

- (instancetype)init {
    self = [super init];
    if (self) {
        _dragHaloSquare = -1;
        _annotations = @[];
        self.needsDisplayOnBoundsChange = YES;
        self.contentsScale = [[UIScreen mainScreen] scale];
    }
    return self;
}

- (void)setFlipped:(BOOL)flipped {
    if (_flipped == flipped) return;
    _flipped = flipped;
    [self setNeedsDisplay];
}

- (void)setDragHaloSquare:(NSInteger)dragHaloSquare {
    if (_dragHaloSquare == dragHaloSquare) return;
    _dragHaloSquare = dragHaloSquare;
    [self setNeedsDisplay];
}

- (void)setAnnotations:(NSArray *)annotations {
    _annotations = annotations ? [annotations copy] : @[];
    [self setNeedsDisplay];
}

- (void)removeAnnotation:(CKBoardAnnotation *)annotation {
    if (!annotation || _annotations.count == 0) return;
    NSMutableArray *mutable = [_annotations mutableCopy];
    [mutable removeObject:annotation];
    _annotations = [mutable copy];
    [self setNeedsDisplay];
}

- (void)removeAllAnnotations {
    if (_annotations.count == 0) return;
    _annotations = @[];
    [self setNeedsDisplay];
}

- (void)redraw {
    [self setNeedsDisplay];
}

- (CGPoint)centerOfSquare:(NSInteger)sq sqSize:(CGFloat)sqSize {
    int f = (int)(sq & 7);
    int r = (int)(sq >> 3);
    int col = self.flipped ? (7 - f) : f;
    int row = self.flipped ? r : (7 - r);
    return CGPointMake((col + 0.5) * sqSize, (row + 0.5) * sqSize);
}

- (UIColor *)uiColorFor:(CKAnnotationColor)c {
    switch (c) {
        case CKAnnotationAmber: return [UIColor colorWithRed:0.88 green:0.64 blue:0.20 alpha:0.78];
        case CKAnnotationRed:   return [UIColor colorWithRed:0.82 green:0.22 blue:0.18 alpha:0.78];
        case CKAnnotationBlue:  return [UIColor colorWithRed:0.25 green:0.55 blue:0.88 alpha:0.78];
        default:                return [UIColor colorWithRed:0.18 green:0.68 blue:0.32 alpha:0.78];
    }
}

- (void)drawInContext:(CGContextRef)ctx {
    CGFloat sz = MIN(self.bounds.size.width, self.bounds.size.height);
    if (sz <= 0) return;
    CGFloat sq = sz / 8.0;

    // Draw drag target halo
    if (self.dragHaloSquare >= 0 && self.dragHaloSquare < 64) {
        CGPoint c = [self centerOfSquare:self.dragHaloSquare sqSize:sq];
        CGRect r = CGRectMake(c.x - sq * 0.5, c.y - sq * 0.5, sq, sq);
        CGContextSaveGState(ctx);
        UIColor *haloCol = [[CKThemeManager sharedManager] accentColor];
        CGContextSetStrokeColorWithColor(ctx, [haloCol colorWithAlphaComponent:0.85].CGColor);
        CGContextSetLineWidth(ctx, MAX(2.0, sq * 0.08));
        CGContextStrokeEllipseInRect(ctx, CGRectInset(r, sq * 0.06, sq * 0.06));
        CGContextRestoreGState(ctx);
    }

    // Draw annotations
    for (CKBoardAnnotation *a in self.annotations) {
        if (a.fromSquare < 0 || a.fromSquare >= 64) continue;
        UIColor *col = [self uiColorFor:a.color];
        CGContextSaveGState(ctx);
        CGContextSetStrokeColorWithColor(ctx, col.CGColor);
        CGContextSetFillColorWithColor(ctx, col.CGColor);

        if (a.toSquare == a.fromSquare || a.toSquare < 0 || a.toSquare >= 64) {
            CGPoint c = [self centerOfSquare:a.fromSquare sqSize:sq];
            CGRect r = CGRectMake(c.x - sq * 0.45, c.y - sq * 0.45, sq * 0.90, sq * 0.90);
            CGContextSetLineWidth(ctx, MAX(2.5, sq * 0.08));
            CGContextStrokeEllipseInRect(ctx, r);
        } else {
            CGPoint p0 = [self centerOfSquare:a.fromSquare sqSize:sq];
            CGPoint p1 = [self centerOfSquare:a.toSquare sqSize:sq];
            CGFloat dx = p1.x - p0.x, dy = p1.y - p0.y;
            CGFloat len = hypot(dx, dy);
            if (len > 1.0) {
                CGFloat ux = dx / len, uy = dy / len;
                CGFloat headLen = sq * 0.38;
                CGFloat headW = sq * 0.28;
                CGFloat lineW = sq * 0.16;

                CGPoint shaftEnd = CGPointMake(p1.x - ux * headLen * 0.72, p1.y - uy * headLen * 0.72);
                CGContextSetLineWidth(ctx, lineW);
                CGContextSetLineCap(ctx, kCGLineCapRound);
                CGContextMoveToPoint(ctx, p0.x + ux * sq * 0.14, p0.y + uy * sq * 0.14);
                CGContextAddLineToPoint(ctx, shaftEnd.x, shaftEnd.y);
                CGContextStrokePath(ctx);

                // Arrowhead
                CGFloat px = -uy, py = ux;
                CGPoint tip = p1;
                CGPoint b1 = CGPointMake(p1.x - ux * headLen + px * headW, p1.y - uy * headLen + py * headW);
                CGPoint b2 = CGPointMake(p1.x - ux * headLen - px * headW, p1.y - uy * headLen - py * headW);
                CGContextMoveToPoint(ctx, tip.x, tip.y);
                CGContextAddLineToPoint(ctx, b1.x, b1.y);
                CGContextAddLineToPoint(ctx, b2.x, b2.y);
                CGContextClosePath(ctx);
                CGContextFillPath(ctx);
            }
        }
        CGContextRestoreGState(ctx);
    }
}

@end
