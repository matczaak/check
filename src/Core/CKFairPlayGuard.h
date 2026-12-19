#import <Foundation/Foundation.h>

extern NSString * const CKFairPlayLockDidChangeNotification;

@interface CKFairPlayGuard : NSObject

+ (instancetype)sharedGuard;

@property (nonatomic, readonly, getter=isAnalysisLocked) BOOL analysisLocked;
@property (nonatomic, copy, readonly) NSString *activeOnlineGameId;

- (void)registerActiveOnlineGame:(NSString *)gameId;
- (void)unregisterActiveOnlineGame:(NSString *)gameId;
- (void)clearAllOnlineGames;

@end
