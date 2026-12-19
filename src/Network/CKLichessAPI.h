#import <Foundation/Foundation.h>
#import "CKHTTPClient.h"
#import "CKNDJSONStream.h"

@interface CKLichessAPI : NSObject

+ (instancetype)sharedAPI;

// Account & Presence
- (void)getAccountWithCompletion:(CKJSONCompletion)completion;
- (void)getPlayingGamesWithCompletion:(CKJSONCompletion)completion;
- (CKNDJSONStream *)streamEventsWithHandler:(CKNDJSONObjectBlock)handler errorHandler:(CKNDJSONErrorBlock)errHandler;
- (CKNDJSONStream *)streamNotificationsWithHandler:(CKNDJSONObjectBlock)handler errorHandler:(CKNDJSONErrorBlock)errHandler;

// Live Play (Board API)
- (CKNDJSONStream *)seekGameRated:(BOOL)rated
                             time:(NSInteger)minutes
                        increment:(NSInteger)incrementSec
                             days:(NSInteger)days
                          variant:(NSString *)variant
                            color:(NSString *)color
                      ratingRange:(NSString *)ratingRange
                       completion:(CKNDJSONObjectBlock)onMatch
                     errorHandler:(CKNDJSONErrorBlock)errHandler;

- (CKNDJSONStream *)streamBoardGame:(NSString *)gameId
                            handler:(CKNDJSONObjectBlock)handler
                       errorHandler:(CKNDJSONErrorBlock)errHandler;

- (void)getGameStateForId:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)exportGamePGNForId:(NSString *)gameId completion:(void (^)(NSString *pgn, NSError *error))completion;
- (void)importGamePGN:(NSString *)pgn completion:(CKJSONCompletion)completion;
- (void)sendMove:(NSString *)uci gameId:(NSString *)gameId offeringDraw:(BOOL)offerDraw completion:(CKJSONCompletion)completion;
- (void)sendChat:(NSString *)text room:(NSString *)room gameId:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)abortGame:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)resignGame:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)respondDraw:(BOOL)accept gameId:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)respondTakeback:(BOOL)accept gameId:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)claimVictory:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)claimDraw:(NSString *)gameId completion:(CKJSONCompletion)completion;
- (void)berserkGame:(NSString *)gameId completion:(CKJSONCompletion)completion;

// Challenges & Lichess AI
- (void)getPendingChallengesWithCompletion:(CKJSONCompletion)completion;
- (void)challengeUser:(NSString *)username rated:(BOOL)rated timeSec:(NSInteger)limitSec increment:(NSInteger)incSec days:(NSInteger)days color:(NSString *)color variant:(NSString *)variant completion:(CKJSONCompletion)completion;
- (void)createOpenChallengeRated:(BOOL)rated timeSec:(NSInteger)limitSec increment:(NSInteger)incSec variant:(NSString *)variant completion:(CKJSONCompletion)completion;
- (void)challengeAILevel:(NSInteger)level timeSec:(NSInteger)limitSec increment:(NSInteger)incSec days:(NSInteger)days color:(NSString *)color variant:(NSString *)variant completion:(CKJSONCompletion)completion;
- (void)acceptChallenge:(NSString *)challengeId completion:(CKJSONCompletion)completion;
- (void)declineChallenge:(NSString *)challengeId completion:(CKJSONCompletion)completion;
- (void)cancelChallenge:(NSString *)challengeId completion:(CKJSONCompletion)completion;

// Puzzles
- (void)getDailyPuzzleWithCompletion:(CKJSONCompletion)completion;
- (void)getPuzzleWithId:(NSString *)puzzleId completion:(CKJSONCompletion)completion;
- (void)getPuzzleThemesWithCompletion:(CKJSONCompletion)completion;
- (void)getPuzzleBatchAngle:(NSString *)angle count:(NSInteger)nb difficulty:(NSString *)difficulty completion:(CKJSONCompletion)completion;
- (void)submitPuzzleBatchAngle:(NSString *)angle solutions:(NSArray *)solutions completion:(CKJSONCompletion)completion;
- (void)getPuzzleDashboardDays:(NSInteger)days completion:(CKJSONCompletion)completion;
- (void)getPuzzleReplayDays:(NSInteger)days theme:(NSString *)theme completion:(CKJSONCompletion)completion;

// Watch (TV & Broadcasts)
- (void)getTVChannelsWithCompletion:(CKJSONCompletion)completion;
- (CKNDJSONStream *)streamTVChannel:(NSString *)channel handler:(CKNDJSONObjectBlock)handler errorHandler:(CKNDJSONErrorBlock)errHandler;
- (void)getBroadcastsCount:(NSInteger)nb completion:(void (^)(NSArray *broadcasts, NSError *error))completion;
- (void)getBroadcastRound:(NSString *)roundId completion:(CKJSONCompletion)completion;
- (void)getBroadcastRoundWithBroadcastId:(NSString *)broadcastId roundId:(NSString *)roundId completion:(CKJSONCompletion)completion;
- (void)getBroadcastRoundPGN:(NSString *)roundId completion:(void (^)(NSString *pgn, NSError *error))completion;

// Tournaments
- (void)getArenaTournamentsWithCompletion:(CKJSONCompletion)completion;
- (void)getSwissTournamentsWithCompletion:(CKJSONCompletion)completion;
- (void)joinArenaTournament:(NSString *)tournamentId completion:(CKJSONCompletion)completion;
- (void)joinSwissTournament:(NSString *)tournamentId completion:(CKJSONCompletion)completion;

// Analysis, Explorer, Tablebase & Studies
- (void)getCloudEvalForFEN:(NSString *)fen multiPV:(NSInteger)multiPV completion:(CKJSONCompletion)completion;
- (void)getCloudEvalForFEN:(NSString *)fen multiPV:(NSInteger)multiPV variant:(NSString *)variant completion:(CKJSONCompletion)completion;
- (void)getExplorerMastersForFEN:(NSString *)fen completion:(CKJSONCompletion)completion;
- (void)getExplorerLichessForFEN:(NSString *)fen completion:(CKJSONCompletion)completion;
- (void)getExplorerLichessForFEN:(NSString *)fen speeds:(NSString *)speeds ratings:(NSString *)ratings completion:(CKJSONCompletion)completion;
- (void)getTablebaseForFEN:(NSString *)fen completion:(CKJSONCompletion)completion;
- (void)getStudiesByUser:(NSString *)username completion:(void (^)(NSArray *studies, NSError *error))completion;
- (void)getStudyPGN:(NSString *)studyId completion:(void (^)(NSString *pgn, NSError *error))completion;

// Profile, Archive & Social (Note: Lichess inbox messaging is web-only; no public API exists)
- (void)getUserProfile:(NSString *)username completion:(CKJSONCompletion)completion;
- (void)getUserActivity:(NSString *)username completion:(CKJSONCompletion)completion;
- (void)getRatingHistory:(NSString *)username completion:(CKJSONCompletion)completion;
- (void)getGamesForUser:(NSString *)username max:(NSInteger)maxGames completion:(void (^)(NSArray *games, NSError *error))completion;
- (void)getGamesForUser:(NSString *)username
                    max:(NSInteger)maxGames
               perfType:(NSString *)perfType
                  rated:(NSNumber *)rated
                  since:(NSNumber *)sinceMs
                  until:(NSNumber *)untilMs
                     vs:(NSString *)vsUser
                  color:(NSString *)color
               analysed:(NSNumber *)analysed
                ongoing:(NSNumber *)ongoing
             completion:(void (^)(NSArray *games, NSError *error))completion;
- (void)getFollowingWithCompletion:(void (^)(NSArray *users, NSError *error))completion;
- (void)getUsersStatus:(NSArray *)userIds completion:(CKJSONCompletion)completion;
- (void)getUsersByIds:(NSArray *)userIds completion:(CKJSONCompletion)completion;
- (void)followUser:(NSString *)username completion:(CKJSONCompletion)completion;
- (void)unfollowUser:(NSString *)username completion:(CKJSONCompletion)completion;
- (void)blockUser:(NSString *)username completion:(CKJSONCompletion)completion;
- (void)unblockUser:(NSString *)username completion:(CKJSONCompletion)completion;
- (void)getBlockedUsersWithCompletion:(CKJSONCompletion)completion;

@end
