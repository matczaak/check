#import <Foundation/Foundation.h>

@interface CKDatabase : NSObject

+ (instancetype)sharedDatabase;

// Puzzles
- (void)savePuzzleBatch:(NSArray *)puzzles angle:(NSString *)angle;
- (NSArray *)unsolvedPuzzlesForAngle:(NSString *)angle limit:(NSInteger)limit;
- (void)markPuzzleSolved:(NSString *)puzzleId;

// Pending Puzzle Submissions (offline sync queue)
- (void)enqueuePuzzleSubmission:(NSString *)puzzleId angle:(NSString *)angle win:(BOOL)win rated:(BOOL)rated;
- (NSArray *)pendingPuzzleSubmissionsForAngle:(NSString *)angle;
- (void)clearPendingPuzzleSubmissions:(NSArray *)puzzleIds;

// Games Archive Cache
- (void)saveCachedGames:(NSArray *)games forUsername:(NSString *)username;
- (NSArray *)cachedGamesForUsername:(NSString *)username limit:(NSInteger)limit;

- (void)clearAllCaches;

@end
