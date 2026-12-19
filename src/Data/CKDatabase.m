#import "CKDatabase.h"
#import <sqlite3.h>

@interface CKDatabase () {
    sqlite3 *_db;
    dispatch_queue_t _dbQueue;
}
@end

@implementation CKDatabase

+ (instancetype)sharedDatabase {
    static CKDatabase *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKDatabase alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _dbQueue = dispatch_queue_create("com.check.sqlite", DISPATCH_QUEUE_SERIAL);
        [self openDatabase];
    }
    return self;
}

- (void)dealloc {
    if (_db) {
        sqlite3_close(_db);
        _db = NULL;
    }
}

- (void)openDatabase {
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *docsDir = paths.count > 0 ? paths[0] : nil;
    if (!docsDir) return;
    NSString *dbPath = [docsDir stringByAppendingPathComponent:@"check.sqlite3"];
    if (sqlite3_open(dbPath.UTF8String, &_db) == SQLITE_OK) {
        NSURL *dbURL = [NSURL fileURLWithPath:dbPath];
        [dbURL setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
        sqlite3_busy_timeout(_db, 5000);
        const char *schema =
            "CREATE TABLE IF NOT EXISTS puzzles ("
            "  id TEXT PRIMARY KEY, angle TEXT, rating INTEGER, json_blob TEXT, solved INTEGER DEFAULT 0"
            ");"
            "CREATE INDEX IF NOT EXISTS idx_puzzles_angle_solved ON puzzles(angle, solved);"
            "CREATE TABLE IF NOT EXISTS pending_puzzle_subs ("
            "  id TEXT PRIMARY KEY, angle TEXT, win INTEGER, rated INTEGER"
            ");"
            "CREATE INDEX IF NOT EXISTS idx_pending_angle ON pending_puzzle_subs(angle);"
            "CREATE TABLE IF NOT EXISTS games_cache ("
            "  id TEXT PRIMARY KEY, username TEXT, created_at INTEGER, json_blob TEXT"
            ");"
            "CREATE INDEX IF NOT EXISTS idx_games_user_created ON games_cache(username, created_at DESC);";
        sqlite3_exec(_db, schema, NULL, NULL, NULL);
    } else if (_db) {
        sqlite3_close(_db);
        _db = NULL;
    }
}

- (void)savePuzzleBatch:(NSArray *)puzzles angle:(NSString *)angle {
    if (![puzzles isKindOfClass:[NSArray class]] || puzzles.count == 0) return;
    NSString *ang = ([angle isKindOfClass:[NSString class]] && angle.length > 0) ? angle : @"mix";
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        BOOL inTx = (sqlite3_exec(self->_db, "BEGIN TRANSACTION;", NULL, NULL, NULL) == SQLITE_OK);
        sqlite3_stmt *stmt = NULL;
        const char *sql = "INSERT OR IGNORE INTO puzzles (id, angle, rating, json_blob, solved) VALUES (?, ?, ?, ?, 0);";
        if (sqlite3_prepare_v2(self->_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
            for (NSDictionary *item in puzzles) {
                if (![item isKindOfClass:[NSDictionary class]]) continue;
                NSDictionary *p = item[@"puzzle"];
                if (![p isKindOfClass:[NSDictionary class]]) continue;
                id pidObj = p[@"id"];
                if (![pidObj isKindOfClass:[NSString class]] || [(NSString *)pidObj length] == 0) continue;
                NSString *pid = (NSString *)pidObj;
                id ratingObj = p[@"rating"];
                NSInteger rating = [ratingObj respondsToSelector:@selector(integerValue)] ? [ratingObj integerValue] : 0;
                NSString *jsonStr = @"{}";
                if ([NSJSONSerialization isValidJSONObject:item]) {
                    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:item options:0 error:nil];
                    if (jsonData) {
                        jsonStr = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding] ?: @"{}";
                    }
                }
                sqlite3_bind_text(stmt, 1, pid.UTF8String, -1, SQLITE_TRANSIENT);
                sqlite3_bind_text(stmt, 2, ang.UTF8String, -1, SQLITE_TRANSIENT);
                sqlite3_bind_int(stmt, 3, (int)rating);
                sqlite3_bind_text(stmt, 4, jsonStr.UTF8String, -1, SQLITE_TRANSIENT);
                sqlite3_step(stmt);
                sqlite3_clear_bindings(stmt);
                sqlite3_reset(stmt);
            }
            sqlite3_finalize(stmt);
            if (inTx) sqlite3_exec(self->_db, "COMMIT;", NULL, NULL, NULL);
        } else if (inTx) {
            sqlite3_exec(self->_db, "ROLLBACK;", NULL, NULL, NULL);
        }
    });
}

- (NSArray *)unsolvedPuzzlesForAngle:(NSString *)angle limit:(NSInteger)limit {
    if (limit <= 0) return @[];
    NSMutableArray *res = [NSMutableArray array];
    NSString *ang = ([angle isKindOfClass:[NSString class]] && angle.length > 0) ? angle : @"mix";
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        sqlite3_stmt *stmt = NULL;
        const char *sql = "SELECT json_blob FROM puzzles WHERE angle = ? AND solved = 0 ORDER BY rowid ASC LIMIT ?;";
        if (sqlite3_prepare_v2(self->_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
            sqlite3_bind_text(stmt, 1, ang.UTF8String, -1, SQLITE_TRANSIENT);
            sqlite3_bind_int(stmt, 2, (int)limit);
            while (sqlite3_step(stmt) == SQLITE_ROW) {
                const unsigned char *txt = sqlite3_column_text(stmt, 0);
                int len = sqlite3_column_bytes(stmt, 0);
                if (txt && len > 0) {
                    NSData *d = [NSData dataWithBytes:txt length:(NSUInteger)len];
                    id obj = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
                    if ([obj isKindOfClass:[NSDictionary class]]) [res addObject:obj];
                }
            }
            sqlite3_finalize(stmt);
        }
    });
    return res;
}

- (void)markPuzzleSolved:(NSString *)puzzleId {
    if (![puzzleId isKindOfClass:[NSString class]] || puzzleId.length == 0) return;
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        sqlite3_stmt *stmt = NULL;
        if (sqlite3_prepare_v2(self->_db, "UPDATE puzzles SET solved = 1 WHERE id = ?;", -1, &stmt, NULL) == SQLITE_OK) {
            sqlite3_bind_text(stmt, 1, puzzleId.UTF8String, -1, SQLITE_TRANSIENT);
            sqlite3_step(stmt);
            sqlite3_finalize(stmt);
        }
    });
}

- (void)enqueuePuzzleSubmission:(NSString *)puzzleId angle:(NSString *)angle win:(BOOL)win rated:(BOOL)rated {
    if (![puzzleId isKindOfClass:[NSString class]] || puzzleId.length == 0) return;
    NSString *ang = ([angle isKindOfClass:[NSString class]] && angle.length > 0) ? angle : @"mix";
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        sqlite3_stmt *stmt = NULL;
        const char *sql = "INSERT OR REPLACE INTO pending_puzzle_subs (id, angle, win, rated) VALUES (?, ?, ?, ?);";
        if (sqlite3_prepare_v2(self->_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
            sqlite3_bind_text(stmt, 1, puzzleId.UTF8String, -1, SQLITE_TRANSIENT);
            sqlite3_bind_text(stmt, 2, ang.UTF8String, -1, SQLITE_TRANSIENT);
            sqlite3_bind_int(stmt, 3, win ? 1 : 0);
            sqlite3_bind_int(stmt, 4, rated ? 1 : 0);
            sqlite3_step(stmt);
            sqlite3_finalize(stmt);
        }
    });
}

- (NSArray *)pendingPuzzleSubmissionsForAngle:(NSString *)angle {
    NSMutableArray *res = [NSMutableArray array];
    NSString *ang = ([angle isKindOfClass:[NSString class]] && angle.length > 0) ? angle : @"mix";
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        sqlite3_stmt *stmt = NULL;
        const char *sql = "SELECT id, win, rated FROM pending_puzzle_subs WHERE angle = ? ORDER BY rowid ASC;";
        if (sqlite3_prepare_v2(self->_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
            sqlite3_bind_text(stmt, 1, ang.UTF8String, -1, SQLITE_TRANSIENT);
            while (sqlite3_step(stmt) == SQLITE_ROW) {
                const char *pid = (const char *)sqlite3_column_text(stmt, 0);
                BOOL win = sqlite3_column_int(stmt, 1) != 0;
                BOOL rated = sqlite3_column_int(stmt, 2) != 0;
                if (pid) {
                    NSString *pidStr = [NSString stringWithUTF8String:pid];
                    if (pidStr) {
                        [res addObject:@{@"id": pidStr, @"win": @(win), @"rated": @(rated)}];
                    }
                }
            }
            sqlite3_finalize(stmt);
        }
    });
    return res;
}

- (void)clearPendingPuzzleSubmissions:(NSArray *)puzzleIds {
    if (![puzzleIds isKindOfClass:[NSArray class]] || puzzleIds.count == 0) return;
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        BOOL inTx = (sqlite3_exec(self->_db, "BEGIN TRANSACTION;", NULL, NULL, NULL) == SQLITE_OK);
        sqlite3_stmt *stmt = NULL;
        if (sqlite3_prepare_v2(self->_db, "DELETE FROM pending_puzzle_subs WHERE id = ?;", -1, &stmt, NULL) == SQLITE_OK) {
            for (NSString *pid in puzzleIds) {
                if (![pid isKindOfClass:[NSString class]] || pid.length == 0) continue;
                sqlite3_bind_text(stmt, 1, pid.UTF8String, -1, SQLITE_TRANSIENT);
                sqlite3_step(stmt);
                sqlite3_clear_bindings(stmt);
                sqlite3_reset(stmt);
            }
            sqlite3_finalize(stmt);
            if (inTx) sqlite3_exec(self->_db, "COMMIT;", NULL, NULL, NULL);
        } else if (inTx) {
            sqlite3_exec(self->_db, "ROLLBACK;", NULL, NULL, NULL);
        }
    });
}

- (void)saveCachedGames:(NSArray *)games forUsername:(NSString *)username {
    if (![games isKindOfClass:[NSArray class]] || games.count == 0 ||
        ![username isKindOfClass:[NSString class]] || username.length == 0) return;
    NSString *userLower = [username lowercaseString];
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        BOOL inTx = (sqlite3_exec(self->_db, "BEGIN TRANSACTION;", NULL, NULL, NULL) == SQLITE_OK);
        sqlite3_stmt *stmt = NULL;
        const char *sql = "INSERT OR REPLACE INTO games_cache (id, username, created_at, json_blob) VALUES (?, ?, ?, ?);";
        if (sqlite3_prepare_v2(self->_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
            for (NSDictionary *g in games) {
                if (![g isKindOfClass:[NSDictionary class]]) continue;
                id gidObj = g[@"id"];
                if (![gidObj isKindOfClass:[NSString class]] || [(NSString *)gidObj length] == 0) continue;
                NSString *gid = (NSString *)gidObj;
                id tsObj = g[@"createdAt"];
                long long ts = [tsObj respondsToSelector:@selector(longLongValue)] ? [tsObj longLongValue] : 0;
                NSString *s = @"{}";
                if ([NSJSONSerialization isValidJSONObject:g]) {
                    NSData *d = [NSJSONSerialization dataWithJSONObject:g options:0 error:nil];
                    if (d) {
                        s = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding] ?: @"{}";
                    }
                }
                sqlite3_bind_text(stmt, 1, gid.UTF8String, -1, SQLITE_TRANSIENT);
                sqlite3_bind_text(stmt, 2, userLower.UTF8String, -1, SQLITE_TRANSIENT);
                sqlite3_bind_int64(stmt, 3, ts);
                sqlite3_bind_text(stmt, 4, s.UTF8String, -1, SQLITE_TRANSIENT);
                sqlite3_step(stmt);
                sqlite3_clear_bindings(stmt);
                sqlite3_reset(stmt);
            }
            sqlite3_finalize(stmt);
            if (inTx) sqlite3_exec(self->_db, "COMMIT;", NULL, NULL, NULL);
        } else if (inTx) {
            sqlite3_exec(self->_db, "ROLLBACK;", NULL, NULL, NULL);
        }
    });
}

- (NSArray *)cachedGamesForUsername:(NSString *)username limit:(NSInteger)limit {
    if (![username isKindOfClass:[NSString class]] || username.length == 0 || limit <= 0) return @[];
    NSMutableArray *res = [NSMutableArray array];
    NSString *userLower = [username lowercaseString];
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        sqlite3_stmt *stmt = NULL;
        const char *sql = "SELECT json_blob FROM games_cache WHERE username = ? ORDER BY created_at DESC LIMIT ?;";
        if (sqlite3_prepare_v2(self->_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
            sqlite3_bind_text(stmt, 1, userLower.UTF8String, -1, SQLITE_TRANSIENT);
            sqlite3_bind_int(stmt, 2, (int)limit);
            while (sqlite3_step(stmt) == SQLITE_ROW) {
                const unsigned char *txt = sqlite3_column_text(stmt, 0);
                int len = sqlite3_column_bytes(stmt, 0);
                if (txt && len > 0) {
                    NSData *d = [NSData dataWithBytes:txt length:(NSUInteger)len];
                    id obj = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
                    if ([obj isKindOfClass:[NSDictionary class]]) [res addObject:obj];
                }
            }
            sqlite3_finalize(stmt);
        }
    });
    return res;
}

- (void)clearAllCaches {
    dispatch_sync(_dbQueue, ^{
        if (!self->_db) return;
        sqlite3_exec(self->_db, "BEGIN TRANSACTION; DELETE FROM puzzles; DELETE FROM games_cache; COMMIT;", NULL, NULL, NULL);
    });
}

@end
