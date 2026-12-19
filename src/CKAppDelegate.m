#import "CKAppDelegate.h"
#import "CKThemeManager.h"
#import "CKSoundManager.h"
#import "CKRootContainerVC.h"
#import "CKPlayLobbyVC.h"
#import "CKPuzzlesVC.h"
#import "CKLearnVC.h"
#import "CKWatchVC.h"
#import "CKClubVC.h"
#import "CKAtelierVC.h"
#import "CKGameVC.h"
#import "CKAuthManager.h"
#import "CKLichessAPI.h"
#import "CKChromeControls.h"
#import "CKFairPlayGuard.h"

@interface CKAppDelegate ()
@property (nonatomic, strong) CKNDJSONStream *eventStream;
@property (nonatomic, strong) NSMutableSet *activeChallengeIds;
@end

@implementation CKAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [application setStatusBarStyle:UIStatusBarStyleBlackOpaque animated:NO];
    [[CKThemeManager sharedManager] applyGlobalAppearance];
    (void)[CKSoundManager sharedManager]; // force lazy init
    _activeChallengeIds = [NSMutableSet set];

    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    CKRootContainerVC *root = [[CKRootContainerVC alloc] init];
    [root setViewController:[[CKPlayLobbyVC alloc] init] forTab:CKAppTabPlay];
    [root setViewController:[[CKPuzzlesVC alloc] init] forTab:CKAppTabPuzzles];
    [root setViewController:[[CKLearnVC alloc] init] forTab:CKAppTabLearn];
    [root setViewController:[[CKWatchVC alloc] init] forTab:CKAppTabWatch];
    [root setViewController:[[CKClubVC alloc] init] forTab:CKAppTabClub];
    [root setViewController:[[CKAtelierVC alloc] init] forTab:CKAppTabAtelier];

    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(authStateChanged)
                                                 name:CKAuthStateDidChangeNotification
                                               object:nil];

    [[CKAuthManager sharedManager] restoreSessionWithCompletion:^(BOOL signedIn) {
        if (signedIn) [self startEventStream];
    }];
    return YES;
}

- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url sourceApplication:(NSString *)sourceApplication annotation:(id)annotation {
    return [[CKAuthManager sharedManager] handleOpenURL:url];
}

- (void)applicationWillResignActive:(UIApplication *)application {
    UIViewController *activeGame = [CKRootContainerVC sharedRoot].activeGameVC;
    if ([activeGame respondsToSelector:@selector(pauseClockForBackground)]) {
        [(CKGameVC *)activeGame pauseClockForBackground];
    }
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    UIViewController *activeGame = [CKRootContainerVC sharedRoot].activeGameVC;
    if ([activeGame respondsToSelector:@selector(resumeClockFromBackground)]) {
        [(CKGameVC *)activeGame resumeClockFromBackground];
    }
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    if ([[CKAuthManager sharedManager] isSignedIn]) {
        [_eventStream stop];
        _eventStream = nil;
        [self startEventStream];
    }
}

- (void)authStateChanged {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self authStateChanged];
        });
        return;
    }
    if ([[CKAuthManager sharedManager] isSignedIn]) {
        [self startEventStream];
    } else {
        [_eventStream stop];
        _eventStream = nil;
    }
}

- (void)startEventStream {
    if (_eventStream.isActive) return;
    __weak typeof(self) weakSelf = self;
    _eventStream = [[CKLichessAPI sharedAPI] streamEventsWithHandler:^(NSDictionary *json) {
        [weakSelf handleLichessEvent:json];
    } errorHandler:^(NSError *error, NSInteger statusCode) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        if (statusCode == 401 || statusCode == 403) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[CKAuthManager sharedManager] signOut];
            });
            return;
        }
        if ([CKHTTPClient isTLSError:error]) {
            return;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            if ([[CKAuthManager sharedManager] isSignedIn] && !s->_eventStream.isActive) {
                [s startEventStream];
            }
        });
    }];
}

- (void)handleLichessEvent:(NSDictionary *)event {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [weakSelf processLichessEvent:event];
    });
}

- (void)processLichessEvent:(NSDictionary *)event {
    if (![event isKindOfClass:[NSDictionary class]]) return;
    NSString *type = event[@"type"];
    if (![type isKindOfClass:[NSString class]]) return;
    if ([type isEqualToString:@"gameStart"]) {
        NSDictionary *game = event[@"game"];
        if (![game isKindOfClass:[NSDictionary class]]) return;
        NSString *gameId = game[@"gameId"] ?: game[@"id"];
        if (![gameId isKindOfClass:[NSString class]] || gameId.length == 0) return;
        if ([[CKRootContainerVC sharedRoot] isPresentingGameWithId:gameId]) return;
        CKGameVC *vc = [[CKGameVC alloc] init];
        vc.gameMode = CKGameModeOnlineLive;
        vc.onlineGameId = gameId;
        [[CKRootContainerVC sharedRoot] presentGameViewController:vc];
    } else if ([type isEqualToString:@"gameFinish"]) {
        NSDictionary *game = event[@"game"];
        if (![game isKindOfClass:[NSDictionary class]]) return;
        NSString *gameId = game[@"gameId"] ?: game[@"id"];
        if ([gameId isKindOfClass:[NSString class]] && gameId.length > 0) {
            // Unlock Fair Play immediately without yanking the finished board off screen
            [[CKFairPlayGuard sharedGuard] unregisterActiveOnlineGame:gameId];
        }
    } else if ([type isEqualToString:@"challenge"]) {
        NSDictionary *ch = event[@"challenge"];
        if (![ch isKindOfClass:[NSDictionary class]]) return;
        NSString *chId = ch[@"id"];
        NSDictionary *challenger = [ch[@"challenger"] isKindOfClass:[NSDictionary class]] ? ch[@"challenger"] : nil;
        NSString *challengerId = [challenger[@"id"] isKindOfClass:[NSString class]] ? challenger[@"id"] : nil;
        NSString *myUser = [[CKAuthManager sharedManager].username lowercaseString];
        if (myUser.length > 0 && challengerId.length > 0 && [[challengerId lowercaseString] isEqualToString:myUser]) {
            return; // Ignore our own outgoing challenge
        }
        NSString *fromUser = [challenger[@"name"] isKindOfClass:[NSString class]] ? challenger[@"name"] : @"Someone";
        NSDictionary *tcDict = [ch[@"timeControl"] isKindOfClass:[NSDictionary class]] ? ch[@"timeControl"] : nil;
        NSString *tc = [tcDict[@"show"] isKindOfClass:[NSString class]] ? tcDict[@"show"] : @"Unlimited";
        if ([chId isKindOfClass:[NSString class]] && chId.length > 0 && ![self.activeChallengeIds containsObject:chId]) {
            [self.activeChallengeIds addObject:chId];
            __weak typeof(self) weakSelf = self;
            [CKAlert showAlertWithTitle:@"Incoming Challenge"
                                message:[NSString stringWithFormat:@"%@ challenges you (%@).", fromUser, tc]
                            cancelTitle:@"Decline"
                           confirmTitle:@"Accept"
                             completion:^(BOOL confirmed) {
                __strong typeof(weakSelf) s = weakSelf;
                if (s && ![s.activeChallengeIds containsObject:chId]) {
                    return;
                }
                [s.activeChallengeIds removeObject:chId];
                if (confirmed) {
                    [[CKLichessAPI sharedAPI] acceptChallenge:chId completion:nil];
                } else {
                    [[CKLichessAPI sharedAPI] declineChallenge:chId completion:nil];
                }
            }];
        }
    } else if ([type isEqualToString:@"challengeCanceled"] || [type isEqualToString:@"challengeDeclined"]) {
        NSDictionary *ch = [event[@"challenge"] isKindOfClass:[NSDictionary class]] ? event[@"challenge"] : nil;
        NSString *chId = ch[@"id"];
        if ([chId isKindOfClass:[NSString class]] && chId.length > 0 && [self.activeChallengeIds containsObject:chId]) {
            [self.activeChallengeIds removeObject:chId];
        }
    }
}

@end
