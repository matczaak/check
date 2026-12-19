#import "CKLichessAPI.h"

static NSString * const kLichessBase = @"https://lichess.org";

static NSError *CKHTTPErrorForStatus(NSInteger statusCode) {
    return [NSError errorWithDomain:@"CKLichess"
                               code:statusCode
                           userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"HTTP %ld", (long)statusCode]}];
}

static NSArray *CKParseNDJSONData(NSData *data) {
    if (data.length == 0) return @[];
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    NSMutableArray *items = [NSMutableArray array];
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        NSString *tr = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (tr.length == 0) continue;
        NSData *ld = [tr dataUsingEncoding:NSUTF8StringEncoding];
        id obj = [NSJSONSerialization JSONObjectWithData:ld options:0 error:nil];
        if ([obj isKindOfClass:[NSDictionary class]]) [items addObject:obj];
    }
    return items;
}

static void CKFetchNDJSONArray(NSString *url, NSTimeInterval timeout, void (^completion)(NSArray *items, NSError *error)) {
    [[CKHTTPClient sharedClient] getURL:url acceptNDJSON:YES timeout:timeout completion:^(NSInteger statusCode, NSData *data, NSError *error) {
        if (error) {
            if (completion) completion(nil, error);
            return;
        }
        if (statusCode < 200 || statusCode >= 300) {
            if (completion) completion(nil, CKHTTPErrorForStatus(statusCode));
            return;
        }
        if (completion) completion(CKParseNDJSONData(data), nil);
    }];
}

static void CKFetchPGNString(NSString *url, void (^completion)(NSString *pgn, NSError *error)) {
    [[CKHTTPClient sharedClient] getURL:url acceptNDJSON:NO timeout:30.0 completion:^(NSInteger statusCode, NSData *data, NSError *error) {
        if (error) {
            if (completion) completion(nil, error);
            return;
        }
        if (statusCode < 200 || statusCode >= 300) {
            if (completion) completion(nil, CKHTTPErrorForStatus(statusCode));
            return;
        }
        NSString *pgn = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
        if (completion) completion(pgn, nil);
    }];
}

@implementation CKLichessAPI

+ (instancetype)sharedAPI {
    static CKLichessAPI *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKLichessAPI alloc] init];
    });
    return shared;
}

#pragma mark - Account & Presence

- (void)getAccountWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/account"] completion:completion];
}

- (void)getPlayingGamesWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/account/playing"] completion:completion];
}

- (CKNDJSONStream *)streamEventsWithHandler:(CKNDJSONObjectBlock)handler errorHandler:(CKNDJSONErrorBlock)errHandler {
    CKNDJSONStream *stream = [[CKNDJSONStream alloc] initWithURL:[kLichessBase stringByAppendingString:@"/api/stream/event"]
                                                          method:@"GET"
                                                        formBody:nil
                                                   objectHandler:handler
                                                    errorHandler:errHandler];
    stream.highPriority = YES;
    [stream start];
    return stream;
}

- (CKNDJSONStream *)streamNotificationsWithHandler:(CKNDJSONObjectBlock)handler errorHandler:(CKNDJSONErrorBlock)errHandler {
    CKNDJSONStream *stream = [[CKNDJSONStream alloc] initWithURL:[kLichessBase stringByAppendingString:@"/api/stream/notification"]
                                                          method:@"GET"
                                                        formBody:nil
                                                   objectHandler:handler
                                                    errorHandler:errHandler];
    stream.highPriority = NO;
    [stream start];
    return stream;
}

#pragma mark - Live Play

- (CKNDJSONStream *)seekGameRated:(BOOL)rated
                             time:(NSInteger)minutes
                        increment:(NSInteger)incrementSec
                             days:(NSInteger)days
                          variant:(NSString *)variant
                            color:(NSString *)color
                      ratingRange:(NSString *)ratingRange
                       completion:(CKNDJSONObjectBlock)onMatch
                     errorHandler:(CKNDJSONErrorBlock)errHandler {
    NSMutableDictionary *params = [NSMutableDictionary dictionary];
    params[@"rated"] = rated ? @"true" : @"false";
    params[@"variant"] = variant ?: @"standard";
    params[@"color"] = color ?: @"random";
    if (days > 0) {
        params[@"days"] = @(days);
    } else {
        params[@"time"] = @(minutes);
        params[@"increment"] = @(incrementSec);
    }
    if (ratingRange.length > 0) params[@"ratingRange"] = ratingRange;

    CKNDJSONStream *stream = [[CKNDJSONStream alloc] initWithURL:[kLichessBase stringByAppendingString:@"/api/board/seek"]
                                                          method:@"POST"
                                                        formBody:params
                                                   objectHandler:onMatch
                                                    errorHandler:errHandler];
    stream.highPriority = YES;
    stream.autoReconnect = NO;
    [stream start];
    return stream;
}

- (CKNDJSONStream *)streamBoardGame:(NSString *)gameId
                            handler:(CKNDJSONObjectBlock)handler
                       errorHandler:(CKNDJSONErrorBlock)errHandler {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/stream/%@", kLichessBase, CKPercentEncodeValue(gameId)];
    CKNDJSONStream *stream = [[CKNDJSONStream alloc] initWithURL:url
                                                          method:@"GET"
                                                        formBody:nil
                                                   objectHandler:handler
                                                    errorHandler:errHandler];
    stream.highPriority = YES;
    [stream start];
    return stream;
}

- (void)getGameStateForId:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/game/%@", kLichessBase, CKPercentEncodeValue(gameId)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)exportGamePGNForId:(NSString *)gameId completion:(void (^)(NSString *pgn, NSError *error))completion {
    NSString *url = [NSString stringWithFormat:@"%@/game/export/%@", kLichessBase, CKPercentEncodeValue(gameId)];
    CKFetchPGNString(url, completion);
}

- (void)importGamePGN:(NSString *)pgn completion:(CKJSONCompletion)completion {
    NSString *url = [kLichessBase stringByAppendingString:@"/api/import"];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{@"pgn": pgn ?: @""} completion:completion];
}

- (void)sendMove:(NSString *)uci gameId:(NSString *)gameId offeringDraw:(BOOL)offerDraw completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/move/%@%@",
                     kLichessBase, CKPercentEncodeValue(gameId), CKPercentEncodeValue(uci), offerDraw ? @"?offeringDraw=true" : @""];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)sendChat:(NSString *)text room:(NSString *)room gameId:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/chat", kLichessBase, CKPercentEncodeValue(gameId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{@"room": room ?: @"player", @"text": text ?: @""} completion:completion];
}

- (void)abortGame:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/abort", kLichessBase, CKPercentEncodeValue(gameId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)resignGame:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/resign", kLichessBase, CKPercentEncodeValue(gameId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)respondDraw:(BOOL)accept gameId:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/draw/%@", kLichessBase, CKPercentEncodeValue(gameId), accept ? @"yes" : @"no"];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)respondTakeback:(BOOL)accept gameId:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/takeback/%@", kLichessBase, CKPercentEncodeValue(gameId), accept ? @"yes" : @"no"];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)claimVictory:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/claim-victory", kLichessBase, CKPercentEncodeValue(gameId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)claimDraw:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/claim-draw", kLichessBase, CKPercentEncodeValue(gameId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)berserkGame:(NSString *)gameId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/board/game/%@/berserk", kLichessBase, CKPercentEncodeValue(gameId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

#pragma mark - Challenges & AI

- (void)getPendingChallengesWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/challenge"] completion:completion];
}

- (void)challengeUser:(NSString *)username rated:(BOOL)rated timeSec:(NSInteger)limitSec increment:(NSInteger)incSec days:(NSInteger)days color:(NSString *)color variant:(NSString *)variant completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/challenge/%@", kLichessBase, CKPercentEncodeValue(username)];
    NSMutableDictionary *p = [NSMutableDictionary dictionaryWithDictionary:@{
        @"rated": rated ? @"true" : @"false",
        @"color": color ?: @"random",
        @"variant": variant ?: @"standard"
    }];
    if (days > 0) p[@"days"] = @(days);
    else {
        p[@"clock.limit"] = @(limitSec);
        p[@"clock.increment"] = @(incSec);
    }
    [[CKHTTPClient sharedClient] postURL:url formParams:p completion:completion];
}

- (void)createOpenChallengeRated:(BOOL)rated timeSec:(NSInteger)limitSec increment:(NSInteger)incSec variant:(NSString *)variant completion:(CKJSONCompletion)completion {
    NSString *url = [kLichessBase stringByAppendingString:@"/api/challenge/open"];
    NSDictionary *p = @{
        @"rated": rated ? @"true" : @"false",
        @"clock.limit": @(limitSec),
        @"clock.increment": @(incSec),
        @"variant": variant ?: @"standard"
    };
    [[CKHTTPClient sharedClient] postURL:url formParams:p completion:completion];
}

- (void)challengeAILevel:(NSInteger)level timeSec:(NSInteger)limitSec increment:(NSInteger)incSec days:(NSInteger)days color:(NSString *)color variant:(NSString *)variant completion:(CKJSONCompletion)completion {
    NSString *url = [kLichessBase stringByAppendingString:@"/api/challenge/ai"];
    NSMutableDictionary *p = [NSMutableDictionary dictionaryWithDictionary:@{
        @"level": @(MAX(1, MIN(8, level))),
        @"color": color ?: @"random",
        @"variant": variant ?: @"standard"
    }];
    if (days > 0) p[@"days"] = @(days);
    else if (limitSec > 0) {
        p[@"clock.limit"] = @(limitSec);
        p[@"clock.increment"] = @(incSec);
    }
    [[CKHTTPClient sharedClient] postURL:url formParams:p completion:completion];
}

- (void)acceptChallenge:(NSString *)challengeId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/challenge/%@/accept", kLichessBase, CKPercentEncodeValue(challengeId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)declineChallenge:(NSString *)challengeId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/challenge/%@/decline", kLichessBase, CKPercentEncodeValue(challengeId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)cancelChallenge:(NSString *)challengeId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/challenge/%@/cancel", kLichessBase, CKPercentEncodeValue(challengeId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

#pragma mark - Puzzles

- (void)getDailyPuzzleWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/puzzle/daily"] completion:completion];
}

- (void)getPuzzleWithId:(NSString *)puzzleId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/puzzle/%@", kLichessBase, CKPercentEncodeValue(puzzleId)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getPuzzleThemesWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/puzzle/activity"] completion:completion];
}

- (void)getPuzzleBatchAngle:(NSString *)angle count:(NSInteger)nb difficulty:(NSString *)difficulty completion:(CKJSONCompletion)completion {
    NSString *ang = angle.length > 0 ? angle : @"mix";
    NSString *diff = difficulty.length > 0 ? difficulty : @"normal";
    // angle is a path segment; CKPercentEncodeValue escapes spaces and special characters safely.
    NSString *url = [NSString stringWithFormat:@"%@/api/puzzle/batch/%@?nb=%ld&difficulty=%@",
                     kLichessBase, CKPercentEncodeValue(ang), (long)MAX(1, nb), CKPercentEncodeValue(diff)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)submitPuzzleBatchAngle:(NSString *)angle solutions:(NSArray *)solutions completion:(CKJSONCompletion)completion {
    NSString *ang = angle.length > 0 ? angle : @"mix";
    NSString *url = [NSString stringWithFormat:@"%@/api/puzzle/batch/%@", kLichessBase, CKPercentEncodeValue(ang)];
    [[CKHTTPClient sharedClient] postURL:url jsonBody:@{@"solutions": solutions ?: @[]} completion:completion];
}

- (void)getPuzzleDashboardDays:(NSInteger)days completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/puzzle/dashboard/%ld", kLichessBase, (long)MAX(1, days)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getPuzzleReplayDays:(NSInteger)days theme:(NSString *)theme completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/puzzle/replay/%ld/%@", kLichessBase, (long)MAX(1, days), CKPercentEncodeValue(theme ?: @"mix")];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

#pragma mark - Watch

- (void)getTVChannelsWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/tv/channels"] completion:completion];
}

- (CKNDJSONStream *)streamTVChannel:(NSString *)channel handler:(CKNDJSONObjectBlock)handler errorHandler:(CKNDJSONErrorBlock)errHandler {
    BOOL isTopRated = (channel.length == 0 || [channel isEqualToString:@"topRated"] || [channel isEqualToString:@"best"]);
    NSString *url = isTopRated
        ? [kLichessBase stringByAppendingString:@"/api/tv/feed"]
        : [NSString stringWithFormat:@"%@/api/tv/%@/feed", kLichessBase, CKPercentEncodeValue(channel)];
    CKNDJSONStream *stream = [[CKNDJSONStream alloc] initWithURL:url method:@"GET" formBody:nil objectHandler:handler errorHandler:errHandler];
    stream.highPriority = NO;
    [stream start];
    return stream;
}

- (void)getBroadcastsCount:(NSInteger)nb completion:(void (^)(NSArray *broadcasts, NSError *error))completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/broadcast?nb=%ld", kLichessBase, (long)MAX(1, nb)];
    CKFetchNDJSONArray(url, 30.0, completion);
}

- (void)getBroadcastRound:(NSString *)roundId completion:(CKJSONCompletion)completion {
    [self getBroadcastRoundWithBroadcastId:@"-" roundId:roundId completion:completion];
}

- (void)getBroadcastRoundWithBroadcastId:(NSString *)broadcastId roundId:(NSString *)roundId completion:(CKJSONCompletion)completion {
    NSString *bId = broadcastId.length > 0 ? broadcastId : @"-";
    NSString *url = [NSString stringWithFormat:@"%@/api/broadcast/%@/-/%@",
                     kLichessBase, CKPercentEncodeValue(bId), CKPercentEncodeValue(roundId)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getBroadcastRoundPGN:(NSString *)roundId completion:(void (^)(NSString *pgn, NSError *error))completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/broadcast/round/%@.pgn", kLichessBase, CKPercentEncodeValue(roundId)];
    CKFetchPGNString(url, completion);
}

#pragma mark - Tournaments

- (void)getArenaTournamentsWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/tournament"] completion:completion];
}

- (void)getSwissTournamentsWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/swiss"] completion:completion];
}

- (void)joinArenaTournament:(NSString *)tournamentId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/tournament/%@/join", kLichessBase, CKPercentEncodeValue(tournamentId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)joinSwissTournament:(NSString *)tournamentId completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/swiss/%@/join", kLichessBase, CKPercentEncodeValue(tournamentId)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

#pragma mark - Analysis, Explorer, Tablebase & Studies

- (void)getCloudEvalForFEN:(NSString *)fen multiPV:(NSInteger)multiPV completion:(CKJSONCompletion)completion {
    [self getCloudEvalForFEN:fen multiPV:multiPV variant:nil completion:completion];
}

- (void)getCloudEvalForFEN:(NSString *)fen multiPV:(NSInteger)multiPV variant:(NSString *)variant completion:(CKJSONCompletion)completion {
    NSMutableString *url = [NSMutableString stringWithFormat:@"%@/api/cloud-eval?fen=%@&multiPv=%ld",
                            kLichessBase, CKPercentEncodeValue(fen), (long)MAX(1, MIN(5, multiPV))];
    if (variant.length > 0) {
        [url appendFormat:@"&variant=%@", CKPercentEncodeValue(variant)];
    }
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getExplorerMastersForFEN:(NSString *)fen completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://explorer.lichess.ovh/masters?fen=%@", CKPercentEncodeValue(fen)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getExplorerLichessForFEN:(NSString *)fen completion:(CKJSONCompletion)completion {
    [self getExplorerLichessForFEN:fen
                            speeds:@"rapid,classical"
                           ratings:@"1600,1800,2000,2200,2500"
                        completion:completion];
}

- (void)getExplorerLichessForFEN:(NSString *)fen speeds:(NSString *)speeds ratings:(NSString *)ratings completion:(CKJSONCompletion)completion {
    NSString *spd = speeds.length > 0 ? speeds : @"rapid,classical";
    NSString *rat = ratings.length > 0 ? ratings : @"1600,1800,2000,2200,2500";
    NSString *url = [NSString stringWithFormat:@"https://explorer.lichess.ovh/lichess?fen=%@&speeds=%@&ratings=%@",
                     CKPercentEncodeValue(fen), CKPercentEncodeValue(spd), CKPercentEncodeValue(rat)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getTablebaseForFEN:(NSString *)fen completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://tablebase.lichess.ovh/standard?fen=%@", CKPercentEncodeValue(fen)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getStudiesByUser:(NSString *)username completion:(void (^)(NSArray *studies, NSError *error))completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/study/by/%@", kLichessBase, CKPercentEncodeValue(username)];
    CKFetchNDJSONArray(url, 30.0, completion);
}

- (void)getStudyPGN:(NSString *)studyId completion:(void (^)(NSString *pgn, NSError *error))completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/study/%@.pgn", kLichessBase, CKPercentEncodeValue(studyId)];
    CKFetchPGNString(url, completion);
}

#pragma mark - Profile, Archive & Social

- (void)getUserProfile:(NSString *)username completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/user/%@", kLichessBase, CKPercentEncodeValue(username)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getUserActivity:(NSString *)username completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/user/%@/activity", kLichessBase, CKPercentEncodeValue(username)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getRatingHistory:(NSString *)username completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/user/%@/rating-history", kLichessBase, CKPercentEncodeValue(username)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getGamesForUser:(NSString *)username max:(NSInteger)maxGames completion:(void (^)(NSArray *games, NSError *error))completion {
    [self getGamesForUser:username
                      max:maxGames
                 perfType:nil
                    rated:nil
                    since:nil
                    until:nil
                       vs:nil
                    color:nil
                 analysed:nil
                  ongoing:nil
               completion:completion];
}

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
             completion:(void (^)(NSArray *games, NSError *error))completion {
    NSMutableString *url = [NSMutableString stringWithFormat:@"%@/api/games/user/%@?max=%ld&pgnInJson=true&opening=true&evals=true",
                            kLichessBase, CKPercentEncodeValue(username), (long)MAX(1, maxGames)];
    if (perfType.length > 0) [url appendFormat:@"&perfType=%@", CKPercentEncodeValue(perfType)];
    if (rated) [url appendFormat:@"&rated=%@", rated.boolValue ? @"true" : @"false"];
    if (sinceMs) [url appendFormat:@"&since=%lld", sinceMs.longLongValue];
    if (untilMs) [url appendFormat:@"&until=%lld", untilMs.longLongValue];
    if (vsUser.length > 0) [url appendFormat:@"&vs=%@", CKPercentEncodeValue(vsUser)];
    if (color.length > 0) [url appendFormat:@"&color=%@", CKPercentEncodeValue(color)];
    if (analysed) [url appendFormat:@"&analysed=%@", analysed.boolValue ? @"true" : @"false"];
    if (ongoing) [url appendFormat:@"&ongoing=%@", ongoing.boolValue ? @"true" : @"false"];

    NSTimeInterval timeout = (maxGames > 30) ? 60.0 : 30.0;
    CKFetchNDJSONArray(url, timeout, completion);
}

- (void)getFollowingWithCompletion:(void (^)(NSArray *users, NSError *error))completion {
    CKFetchNDJSONArray([kLichessBase stringByAppendingString:@"/api/rel/following"], 30.0, completion);
}

- (void)getUsersStatus:(NSArray *)userIds completion:(CKJSONCompletion)completion {
    if (userIds.count == 0) {
        if (completion) completion(200, @[], nil);
        return;
    }
    NSString *ids = [userIds componentsJoinedByString:@","];
    NSString *url = [NSString stringWithFormat:@"%@/api/users/status?ids=%@", kLichessBase, CKPercentEncodeValue(ids)];
    [[CKHTTPClient sharedClient] getJSON:url completion:completion];
}

- (void)getUsersByIds:(NSArray *)userIds completion:(CKJSONCompletion)completion {
    if (userIds.count == 0) {
        if (completion) completion(200, @[], nil);
        return;
    }
    NSString *url = [kLichessBase stringByAppendingString:@"/api/users"];
    NSData *body = [[userIds componentsJoinedByString:@","] dataUsingEncoding:NSUTF8StringEncoding];
    [[CKHTTPClient sharedClient] postURL:url rawBody:body contentType:@"text/plain" completion:^(NSInteger statusCode, NSData *data, NSError *error) {
        if (error) {
            if (completion) completion(statusCode, nil, error);
            return;
        }
        NSError *jsonErr = nil;
        id obj = data.length > 0 ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr] : nil;
        NSError *outErr = (statusCode < 200 || statusCode >= 300)
            ? [NSError errorWithDomain:@"CKHTTPClient" code:statusCode userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"HTTP %ld", (long)statusCode]}]
            : jsonErr;
        if (completion) completion(statusCode, obj, outErr);
    }];
}

- (void)followUser:(NSString *)username completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/rel/follow/%@", kLichessBase, CKPercentEncodeValue(username)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)unfollowUser:(NSString *)username completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/rel/unfollow/%@", kLichessBase, CKPercentEncodeValue(username)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)blockUser:(NSString *)username completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/rel/block/%@", kLichessBase, CKPercentEncodeValue(username)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)unblockUser:(NSString *)username completion:(CKJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"%@/api/rel/unblock/%@", kLichessBase, CKPercentEncodeValue(username)];
    [[CKHTTPClient sharedClient] postURL:url formParams:@{} completion:completion];
}

- (void)getBlockedUsersWithCompletion:(CKJSONCompletion)completion {
    [[CKHTTPClient sharedClient] getJSON:[kLichessBase stringByAppendingString:@"/api/rel/block"] completion:completion];
}

@end
