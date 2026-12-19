#import "CKAuthManager.h"
#import "CKHTTPClient.h"
#import "CKDatabase.h"
#import <Security/Security.h>
#import <CommonCrypto/CommonDigest.h>
#import <UIKit/UIKit.h>

NSString * const CKAuthStateDidChangeNotification = @"CKAuthStateDidChangeNotification";
NSString * const CKOAuthFailedNotification = @"CKOAuthFailedNotification";

static NSString * const kCKKeychainService = @"pl.kacper.check";
static NSString * const kCKKeychainAccount = @"lichess_oauth_token";
static NSString * const kCKOAuthClientId = @"check-ios6";
static NSString * const kCKOAuthRedirectURI = @"pl.kacper.check://oauth";
static NSString * const kCKPendingVerifierDefaultsKey = @"CKOAuthPendingCodeVerifier";
static NSString * const kCKPendingStateDefaultsKey = @"CKOAuthPendingState";

@interface CKAuthManager ()
@property (nonatomic, copy, readwrite) NSString *accessToken;
@property (nonatomic, copy, readwrite) NSString *username;
@property (nonatomic, strong, readwrite) NSDictionary *accountProfile;
@property (nonatomic, copy) NSString *pendingCodeVerifier;
@property (nonatomic, copy) NSString *pendingState;
@end

@implementation CKAuthManager

+ (instancetype)sharedManager {
    static CKAuthManager *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKAuthManager alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _pendingCodeVerifier = [[ud stringForKey:kCKPendingVerifierDefaultsKey] copy];
        _pendingState = [[ud stringForKey:kCKPendingStateDefaultsKey] copy];
    }
    return self;
}

- (void)setPendingOAuthVerifier:(NSString *)verifier state:(NSString *)state {
    self.pendingCodeVerifier = verifier;
    self.pendingState = state;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if (verifier.length > 0) {
        [ud setObject:verifier forKey:kCKPendingVerifierDefaultsKey];
    } else {
        [ud removeObjectForKey:kCKPendingVerifierDefaultsKey];
    }
    if (state.length > 0) {
        [ud setObject:state forKey:kCKPendingStateDefaultsKey];
    } else {
        [ud removeObjectForKey:kCKPendingStateDefaultsKey];
    }
    [ud synchronize];
}

- (BOOL)isSignedIn {
    return self.accessToken.length > 0;
}

#pragma mark - Keychain

static NSString * const kCKFallbackTokenDefaultsKey = @"CKFallbackAuthToken";

- (void)saveTokenToKeychain:(NSString *)token {
    NSData *data = [token dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *query = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: kCKKeychainService,
        (__bridge id)kSecAttrAccount: kCKKeychainAccount
    };
    SecItemDelete((__bridge CFDictionaryRef)query);
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if (data.length > 0) {
        NSMutableDictionary *add = [query mutableCopy];
        add[(__bridge id)kSecValueData] = data;
        add[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
        OSStatus st = SecItemAdd((__bridge CFDictionaryRef)add, NULL);
        if (st == errSecSuccess) {
            [ud removeObjectForKey:kCKFallbackTokenDefaultsKey];
        } else {
            // Jailbroken /Applications builds without keychain entitlements may return errSecMissingEntitlement (-34018)
            [ud setObject:token forKey:kCKFallbackTokenDefaultsKey];
        }
    } else {
        [ud removeObjectForKey:kCKFallbackTokenDefaultsKey];
    }
    [ud synchronize];
}

- (NSString *)loadTokenFromKeychain {
    NSDictionary *query = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: kCKKeychainService,
        (__bridge id)kSecAttrAccount: kCKKeychainAccount,
        (__bridge id)kSecReturnData: @YES,
        (__bridge id)kSecMatchLimit: (__bridge id)kSecMatchLimitOne
    };
    CFTypeRef result = NULL;
    OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (st == errSecSuccess && result != NULL) {
        NSData *data = (__bridge_transfer NSData *)result;
        return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    }
    return [[NSUserDefaults standardUserDefaults] stringForKey:kCKFallbackTokenDefaultsKey];
}

#pragma mark - Session

- (void)restoreSessionWithCompletion:(void (^)(BOOL signedIn))completion {
    NSString *tok = [self loadTokenFromKeychain];
    if (tok.length == 0) {
        if (completion) completion(NO);
        return;
    }
    self.accessToken = tok;
    [[CKHTTPClient sharedClient] setBearerToken:tok];
    [[NSNotificationCenter defaultCenter] postNotificationName:CKAuthStateDidChangeNotification object:self];
    [self validateCurrentTokenWithCompletion:^(BOOL ok, NSString *errMsg) {
        if (completion) completion(self.isSignedIn);
    }];
}

- (void)validateCurrentTokenWithCompletion:(void (^)(BOOL success, NSString *errorMessage))completion {
    [[CKHTTPClient sharedClient] getJSON:@"https://lichess.org/api/account"
                              completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
            self.accountProfile = (NSDictionary *)jsonObject;
            self.username = self.accountProfile[@"username"] ?: self.accountProfile[@"id"];
            [[NSNotificationCenter defaultCenter] postNotificationName:CKAuthStateDidChangeNotification object:self];
            if (completion) completion(YES, nil);
        } else {
            BOOL isAuthFailure = (statusCode == 401 || statusCode == 403);
            if (isAuthFailure) {
                [self signOut];
            }
            NSString *msg = error.localizedDescription ?: [NSString stringWithFormat:@"HTTP %ld", (long)statusCode];
            if (completion) completion(NO, msg);
        }
    }];
}

#pragma mark - OAuth2 + PKCE

- (NSData *)randomBytes:(size_t)count {
    NSMutableData *data = [NSMutableData dataWithLength:count];
    uint8_t *bytes = (uint8_t *)data.mutableBytes;
    if (SecRandomCopyBytes(kSecRandomDefault, count, bytes) != 0) {
        for (size_t i = 0; i < count; ++i) bytes[i] = (uint8_t)arc4random_uniform(256);
    }
    return data;
}

+ (NSString *)base64URLEncode:(NSData *)data {
    // iOS 6 compatible base64 encoding
    static const char tbl[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
    const uint8_t *in = (const uint8_t *)data.bytes;
    NSUInteger len = data.length;
    NSMutableString *out = [NSMutableString stringWithCapacity:((len + 2) / 3) * 4];
    for (NSUInteger i = 0; i < len; i += 3) {
        uint32_t val = ((uint32_t)in[i]) << 16;
        if (i + 1 < len) val |= ((uint32_t)in[i + 1]) << 8;
        if (i + 2 < len) val |= ((uint32_t)in[i + 2]);
        [out appendFormat:@"%c", tbl[(val >> 18) & 0x3F]];
        [out appendFormat:@"%c", tbl[(val >> 12) & 0x3F]];
        if (i + 1 < len) [out appendFormat:@"%c", tbl[(val >> 6) & 0x3F]];
        if (i + 2 < len) [out appendFormat:@"%c", tbl[val & 0x3F]];
    }
    return out;
}

- (void)beginOAuthLogin {
    NSString *verifier = [CKAuthManager base64URLEncode:[self randomBytes:48]];
    NSString *state = [CKAuthManager base64URLEncode:[self randomBytes:16]];
    [self setPendingOAuthVerifier:verifier state:state];

    NSData *vData = [verifier dataUsingEncoding:NSASCIIStringEncoding];
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(vData.bytes, (CC_LONG)vData.length, digest);
    NSString *challenge = [CKAuthManager base64URLEncode:[NSData dataWithBytes:digest length:sizeof(digest)]];

    NSString *scopes = @"board:play%20challenge:read%20challenge:write%20puzzle:read%20puzzle:write%20study:read%20follow:read%20follow:write";
    NSString *urlStr = [NSString stringWithFormat:
                        @"https://lichess.org/oauth?response_type=code&client_id=%@&redirect_uri=%@&code_challenge_method=S256&code_challenge=%@&scope=%@&state=%@",
                        kCKOAuthClientId, @"pl.kacper.check%3A%2F%2Foauth", challenge, scopes, state];
    [[UIApplication sharedApplication] openURL:[NSURL URLWithString:urlStr]];
}

- (BOOL)handleOpenURL:(NSURL *)url {
    if (!url.scheme || [url.scheme caseInsensitiveCompare:@"pl.kacper.check"] != NSOrderedSame) return NO;
    if (url.host.length > 0 && [url.host caseInsensitiveCompare:@"oauth"] != NSOrderedSame) return NO;
    NSMutableDictionary *p = [NSMutableDictionary dictionary];
    for (NSString *pair in [url.query componentsSeparatedByString:@"&"]) {
        NSRange eq = [pair rangeOfString:@"="];
        if (eq.location != NSNotFound) {
            NSString *rawK = [pair substringToIndex:eq.location];
            NSString *rawV = [pair substringFromIndex:eq.location + 1];
            NSString *k = [rawK stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding] ?: rawK;
            NSString *v = [[rawV stringByReplacingOccurrencesOfString:@"+" withString:@" "]
                           stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding] ?: rawV;
            p[k] = v;
        }
    }
    if (p[@"error"]) {
        [self setPendingOAuthVerifier:nil state:nil];
        NSString *desc = p[@"error_description"] ?: p[@"error"];
        [[NSNotificationCenter defaultCenter] postNotificationName:CKOAuthFailedNotification
                                                            object:self
                                                          userInfo:@{@"message": desc ?: @""}];
        return YES;
    }

    NSString *code = p[@"code"];
    NSString *state = p[@"state"];
    if (code.length == 0 || self.pendingCodeVerifier.length == 0) return NO;
    if (self.pendingState.length == 0 || ![state isEqualToString:self.pendingState]) {
        [self setPendingOAuthVerifier:nil state:nil];
        [[NSNotificationCenter defaultCenter] postNotificationName:CKOAuthFailedNotification
                                                            object:self
                                                          userInfo:@{@"message": @"OAuth state mismatch"}];
        return NO;
    }

    NSDictionary *params = @{
        @"grant_type": @"authorization_code",
        @"code": code,
        @"code_verifier": self.pendingCodeVerifier,
        @"redirect_uri": kCKOAuthRedirectURI,
        @"client_id": kCKOAuthClientId
    };
    [self setPendingOAuthVerifier:nil state:nil];

    [[CKHTTPClient sharedClient] postURL:@"https://lichess.org/api/token"
                              formParams:params
                              completion:^(NSInteger statusCode, id jsonObject, NSError *error) {
        if (statusCode == 200 && [jsonObject isKindOfClass:[NSDictionary class]]) {
            NSString *tok = jsonObject[@"access_token"];
            if (tok.length > 0) {
                [self signInWithPersonalToken:tok completion:^(BOOL success, NSString *errorMessage) {
                    if (!success) {
                        [[NSNotificationCenter defaultCenter] postNotificationName:CKOAuthFailedNotification
                                                                            object:self
                                                                          userInfo:@{@"message": errorMessage ?: @"Account validation failed"}];
                    }
                }];
                return;
            }
        }
        NSString *msg = error.localizedDescription ?: [NSString stringWithFormat:@"OAuth token exchange failed (HTTP %ld)", (long)statusCode];
        [[NSNotificationCenter defaultCenter] postNotificationName:CKOAuthFailedNotification
                                                            object:self
                                                          userInfo:@{@"message": msg}];
    }];
    return YES;
}

#pragma mark - Personal Token

- (void)openPersonalTokenPageInSafari {
    NSString *urlStr = @"https://lichess.org/account/oauth/token/create?description=Check+iOS6&scopes%5B%5D=board:play&scopes%5B%5D=challenge:read&scopes%5B%5D=challenge:write&scopes%5B%5D=puzzle:read&scopes%5B%5D=puzzle:write&scopes%5B%5D=study:read&scopes%5B%5D=follow:read";
    [[UIApplication sharedApplication] openURL:[NSURL URLWithString:urlStr]];
}

- (void)signInWithPersonalToken:(NSString *)token completion:(void (^)(BOOL success, NSString *errorMessage))completion {
    NSString *trimmed = [token stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        if (completion) completion(NO, @"Empty token");
        return;
    }
    self.accessToken = trimmed;
    [[CKHTTPClient sharedClient] setBearerToken:trimmed];
    [self validateCurrentTokenWithCompletion:^(BOOL success, NSString *errorMessage) {
        if (success) {
            [self saveTokenToKeychain:trimmed];
        } else {
            self.accessToken = nil;
            [[CKHTTPClient sharedClient] setBearerToken:nil];
        }
        if (completion) completion(success, errorMessage);
    }];
}

- (void)signOut {
    self.accessToken = nil;
    self.username = nil;
    self.accountProfile = nil;
    [self setPendingOAuthVerifier:nil state:nil];
    [[CKHTTPClient sharedClient] setBearerToken:nil];
    [self saveTokenToKeychain:@""];
    [[CKDatabase sharedDatabase] clearAllCaches];
    [[NSNotificationCenter defaultCenter] postNotificationName:CKAuthStateDidChangeNotification object:self];
}

@end
