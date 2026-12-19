#import <Foundation/Foundation.h>

@interface CKMoveObj : NSObject
@property (nonatomic, assign) NSInteger fromSquare;
@property (nonatomic, assign) NSInteger toSquare;
@property (nonatomic, assign) NSInteger displayToSquare;
@property (nonatomic, copy) NSString *uci;
@property (nonatomic, copy) NSString *san;
@property (nonatomic, assign) BOOL isPromotion;
@property (nonatomic, copy) NSString *promotionChar;
@property (nonatomic, assign) BOOL isCastling;
@property (nonatomic, assign) BOOL isEnPassant;
@property (nonatomic, assign) BOOL isCapture;
@end

@interface CKPGNMoveNode : NSObject
@property (nonatomic, copy) NSString *uci;
@property (nonatomic, copy) NSString *san;
@property (nonatomic, copy) NSString *fenAfter;
@property (nonatomic, copy) NSString *comment;
@property (nonatomic, assign) NSInteger ply;
@property (nonatomic, strong) NSArray *children; // NSArray<CKPGNMoveNode *>
@end

@interface CKPGNParseResult : NSObject
@property (nonatomic, strong) NSDictionary *headers;
@property (nonatomic, copy) NSString *initialFEN;
@property (nonatomic, assign) BOOL isChess960;
@property (nonatomic, copy) NSString *result;
@property (nonatomic, strong) CKPGNMoveNode *rootNode;
@end

@interface CKChessPosition : NSObject <NSCopying>

- (instancetype)init;
- (instancetype)initWithFEN:(NSString *)fen chess960:(BOOL)chess960;

- (BOOL)setFEN:(NSString *)fen chess960:(BOOL)chess960;
- (void)resetToStartPos;
- (NSString *)fen;
@property (nonatomic, readonly) BOOL isChess960;
@property (nonatomic, readonly) NSInteger sideToMove; // 0 = White, 1 = Black
@property (nonatomic, readonly) NSInteger fullmoveNumber;
@property (nonatomic, readonly) NSInteger halfmoveClock;

// Returns @"wK", @"bP", etc., or nil if empty. sq in 0..63 (a1=0, h1=7, a8=56, h8=63)
- (NSString *)pieceCodeAtSquare:(NSInteger)sq;
- (NSInteger)pieceColorAtSquare:(NSInteger)sq; // 0=W, 1=B, -1=none
- (NSInteger)kingSquareForColor:(NSInteger)color;

- (NSArray *)legalMoves; // NSArray<CKMoveObj *>
- (NSArray *)legalMovesFromSquare:(NSInteger)fromSq;
- (BOOL)makeUCIMove:(NSString *)uci;
- (NSString *)sanForUCIMove:(NSString *)uci;

- (BOOL)isInCheck;
- (BOOL)isCheckmate;
- (BOOL)isStalemate;
- (BOOL)isInsufficientMaterial;
- (BOOL)isFiftyMoveDraw;
- (BOOL)isThreefoldRepetition;
- (NSInteger)materialBalance; // White - Black in pawns

// Returns dictionary @{@"w": @[@"p",...], @"b": @[@"n",...]} of captured pieces relative to standard set
- (NSDictionary *)capturedPiecesFromStart;

// Client-side premove validation (pseudo-legal geometry for piece at fromSq -> toSq)
- (BOOL)isPseudoLegalPremoveFrom:(NSInteger)fromSq to:(NSInteger)toSq forColor:(NSInteger)color;
- (NSString *)resolveLegalUCIMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar;

+ (NSString *)squareName:(NSInteger)sq;
+ (NSInteger)squareFromName:(NSString *)name;
+ (CKPGNParseResult *)parsePGN:(NSString *)pgnText;
+ (NSArray *)sanListFromUCIMoves:(NSArray *)uciMoves initialFEN:(NSString *)fen chess960:(BOOL)chess960;

@end
