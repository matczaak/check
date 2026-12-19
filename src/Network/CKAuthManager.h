#import <Foundation/Foundation.h>

extern NSString * const CKAuthStateDidChangeNotification;
extern NSString * const CKOAuthFailedNotification;

@interface CKAuthManager : NSObject

+ (instancetype)sharedManager;

@property (nonatomic, readonly, getter=isSignedIn) BOOL signedIn;
@property (nonatomic, copy, readonly) NSString *accessToken;
@property (nonatomic, copy, readonly) NSString *username;
@property (nonatomic, strong, readonly) NSDictionary *accountProfile;

- (void)restoreSessionWithCompletion:(void (^)(BOOL signedIn))completion;

// Mode 1: OAuth2 + PKCE
- (void)beginOAuthLogin;
- (BOOL)handleOpenURL:(NSURL *)url;

// Mode 2: Personal Access Token
- (void)openPersonalTokenPageInSafari;
- (void)signInWithPersonalToken:(NSString *)token completion:(void (^)(BOOL success, NSString *errorMessage))completion;

- (void)signOut;

@end
