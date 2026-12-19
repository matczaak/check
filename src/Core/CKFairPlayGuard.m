#import "CKFairPlayGuard.h"

NSString * const CKFairPlayLockDidChangeNotification = @"CKFairPlayLockDidChangeNotification";

@interface CKFairPlayGuard ()
@property (nonatomic, strong) NSMutableOrderedSet *activeGameIds;
@end

@implementation CKFairPlayGuard

+ (instancetype)sharedGuard {
    static CKFairPlayGuard *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKFairPlayGuard alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _activeGameIds = [NSMutableOrderedSet orderedSet];
    }
    return self;
}

- (BOOL)isAnalysisLocked {
    @synchronized(self.activeGameIds) {
        return self.activeGameIds.count > 0;
    }
}

- (NSString *)activeOnlineGameId {
    @synchronized(self.activeGameIds) {
        return self.activeGameIds.count > 0 ? self.activeGameIds[0] : nil;
    }
}

- (void)registerActiveOnlineGame:(NSString *)gameId {
    if (gameId.length == 0) return;
    BOOL changed = NO;
    @synchronized(self.activeGameIds) {
        BOOL wasLocked = (self.activeGameIds.count > 0);
        [self.activeGameIds addObject:gameId];
        changed = (!wasLocked && self.activeGameIds.count > 0);
    }
    if (changed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:CKFairPlayLockDidChangeNotification object:self];
        });
    }
}

- (void)unregisterActiveOnlineGame:(NSString *)gameId {
    if (gameId.length == 0) return;
    BOOL changed = NO;
    @synchronized(self.activeGameIds) {
        BOOL wasLocked = (self.activeGameIds.count > 0);
        [self.activeGameIds removeObject:gameId];
        changed = (wasLocked && self.activeGameIds.count == 0);
    }
    if (changed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:CKFairPlayLockDidChangeNotification object:self];
        });
    }
}

- (void)clearAllOnlineGames {
    BOOL changed = NO;
    @synchronized(self.activeGameIds) {
        changed = (self.activeGameIds.count > 0);
        [self.activeGameIds removeAllObjects];
    }
    if (changed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:CKFairPlayLockDidChangeNotification object:self];
        });
    }
}

@end
