#import <Foundation/Foundation.h>

@interface CKStockfishInfo : NSObject
@property (nonatomic, assign) NSInteger depth;
@property (nonatomic, assign) NSInteger multiPV;
@property (nonatomic, assign) NSInteger scoreCP;      // centipawns from side-to-move perspective
@property (nonatomic, assign) BOOL isMate;
@property (nonatomic, assign) NSInteger mateIn;       // positive = mating, negative = getting mated
@property (nonatomic, strong) NSArray *pvUCI;         // NSArray<NSString *>
@property (nonatomic, assign) unsigned long long nodes;
@property (nonatomic, assign) NSInteger nps;
@end

typedef void (^CKStockfishBestMoveBlock)(NSString *bestMoveUCI);
typedef void (^CKStockfishInfoBlock)(CKStockfishInfo *info);
typedef void (^CKStockfishEvalBlock)(CKStockfishInfo *info, NSString *bestMoveUCI);

@interface CKLocalStockfish : NSObject

+ (instancetype)sharedEngine;

- (void)startEngine;
- (void)stopSearch;

// Bot play (respects CKFairPlayGuard — refuses if live online game is active)
- (void)requestBestMoveForFEN:(NSString *)fen
                        moves:(NSArray *)uciMoves
                   movetimeMs:(NSInteger)movetimeMs
                          elo:(NSInteger)elo
                     chess960:(BOOL)chess960
                   completion:(CKStockfishBestMoveBlock)completion;

// Quick timed evaluation + best move (for Lichess Practice engine)
- (void)evaluateFEN:(NSString *)fen
              moves:(NSArray *)uciMoves
         movetimeMs:(NSInteger)movetimeMs
         completion:(CKStockfishEvalBlock)completion;

// Infinite/deep analysis (respects CKFairPlayGuard)
- (void)startAnalysisForFEN:(NSString *)fen
                      moves:(NSArray *)uciMoves
                    multiPV:(NSInteger)multiPV
                   chess960:(BOOL)chess960
                infoHandler:(CKStockfishInfoBlock)infoHandler;

@end
