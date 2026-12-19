#import <Foundation/Foundation.h>

extern NSString * const CKTLSFailureNotification;
extern NSString * const CKRateLimitDidTriggerNotification;

typedef void (^CKHTTPCompletion)(NSInteger statusCode, NSData *data, NSError *error);
typedef void (^CKJSONCompletion)(NSInteger statusCode, id jsonObject, NSError *error);

/// Percent-encodes a URL path segment, query value, or form parameter (RFC 3986 + space).
NSString *CKPercentEncodeValue(NSString *s);

@interface CKHTTPRequestHandle : NSObject
@property (nonatomic, assign, readonly, getter=isCancelled) BOOL cancelled;
- (void)cancel;
@end

@interface CKHTTPClient : NSObject

+ (instancetype)sharedClient;

@property (atomic, copy) NSString *bearerToken;
@property (nonatomic, readonly) BOOL tlsFixDetected;

+ (NSString *)userAgentString;
+ (BOOL)isTLSError:(NSError *)error;
- (void)notifyTLSFailureWithError:(NSError *)error;

- (NSTimeInterval)rateLimitRemainingSeconds;
- (void)triggerRateLimitPause:(NSTimeInterval)seconds;

- (CKHTTPRequestHandle *)getURL:(NSString *)urlString
                     completion:(CKHTTPCompletion)completion;

- (CKHTTPRequestHandle *)getURL:(NSString *)urlString
                   acceptNDJSON:(BOOL)ndjson
                     completion:(CKHTTPCompletion)completion;

- (CKHTTPRequestHandle *)getURL:(NSString *)urlString
                   acceptNDJSON:(BOOL)ndjson
                        timeout:(NSTimeInterval)timeout
                     completion:(CKHTTPCompletion)completion;

- (CKHTTPRequestHandle *)getJSON:(NSString *)urlString
                      completion:(CKJSONCompletion)completion;

- (CKHTTPRequestHandle *)getJSON:(NSString *)urlString
                         timeout:(NSTimeInterval)timeout
                      completion:(CKJSONCompletion)completion;

/// Posts application/x-www-form-urlencoded parameters (`params` may be nil or empty).
- (CKHTTPRequestHandle *)postURL:(NSString *)urlString
                      formParams:(NSDictionary *)params
                      completion:(CKJSONCompletion)completion;

- (CKHTTPRequestHandle *)postURL:(NSString *)urlString
                        jsonBody:(id)jsonObj
                      completion:(CKJSONCompletion)completion;

- (CKHTTPRequestHandle *)postURL:(NSString *)urlString
                         rawBody:(NSData *)body
                     contentType:(NSString *)contentType
                      completion:(CKHTTPCompletion)completion;

@end
