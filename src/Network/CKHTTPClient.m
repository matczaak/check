#import "CKHTTPClient.h"
#import "CKChromeControls.h"

NSString * const CKTLSFailureNotification = @"CKTLSFailureNotification";
NSString * const CKRateLimitDidTriggerNotification = @"CKRateLimitDidTriggerNotification";

NSString *CKPercentEncodeValue(NSString *s) {
    if (!s) return @"";
    CFStringRef enc = CFURLCreateStringByAddingPercentEscapes(kCFAllocatorDefault,
                                                              (__bridge CFStringRef)s,
                                                              NULL,
                                                              CFSTR("!*'();:@&=+$,/?%#[] "),
                                                              kCFStringEncodingUTF8);
    return CFBridgingRelease(enc);
}

@interface CKHTTPClient ()
@property (nonatomic, strong) dispatch_queue_t restQueue;
@property (nonatomic, assign) NSTimeInterval rateLimitPauseUntil;
@property (nonatomic, assign) BOOL tlsAlertShown;
- (void)resetTLSAlertShown;
@end

@interface CKHTTPRequestOp : NSObject <NSURLConnectionDataDelegate>
@property (nonatomic, strong) NSMutableURLRequest *request;
@property (nonatomic, strong) NSMutableData *buffer;
@property (nonatomic, assign) NSInteger statusCode;
@property (nonatomic, copy) CKHTTPCompletion completion;
@property (nonatomic, strong) NSURLConnection *connection;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, assign) BOOL cancelled;
@property (nonatomic, strong) dispatch_semaphore_t doneSem;
- (void)cancelWithError:(NSError *)error;
@end

@implementation CKHTTPRequestHandle {
    __weak CKHTTPRequestOp *_op;
    BOOL _cancelled;
}

- (instancetype)initWithOp:(CKHTTPRequestOp *)op {
    self = [super init];
    if (self) {
        _op = op;
    }
    return self;
}

- (BOOL)isCancelled {
    return _cancelled;
}

- (void)cancel {
    if (_cancelled) return;
    _cancelled = YES;
    CKHTTPRequestOp *op = _op;
    if (op) {
        NSError *err = [NSError errorWithDomain:NSURLErrorDomain
                                           code:NSURLErrorCancelled
                                       userInfo:@{NSLocalizedDescriptionKey: @"Request cancelled"}];
        [op cancelWithError:err];
    }
}

@end

@implementation CKHTTPRequestOp

- (void)cancelWithError:(NSError *)error {
    CKHTTPCompletion cb = nil;
    @synchronized(self) {
        if (self.finished) return;
        self.finished = YES;
        self.cancelled = YES;
        cb = self.completion;
        self.completion = nil;
    }
    if (self.doneSem) dispatch_semaphore_signal(self.doneSem);
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.connection) {
            [self.connection cancel];
            self.connection = nil;
        }
        if (cb) cb(0, nil, error);
    });
}

- (void)connection:(NSURLConnection *)connection didReceiveResponse:(NSURLResponse *)response {
    Class httpCls = NSClassFromString(@"NSHTTPURLResponse");
    if (httpCls && [response isKindOfClass:httpCls]) {
        self.statusCode = [(NSHTTPURLResponse *)response statusCode];
    }
    [[CKHTTPClient sharedClient] resetTLSAlertShown];
    self.buffer = [NSMutableData data];
}

- (void)connection:(NSURLConnection *)connection didReceiveData:(NSData *)data {
    [self.buffer appendData:data];
}

- (void)connectionDidFinishLoading:(NSURLConnection *)connection {
    CKHTTPCompletion cb = nil;
    @synchronized(self) {
        if (self.finished) return;
        self.finished = YES;
        cb = self.completion;
        self.completion = nil;
    }
    NSData *outData = [self.buffer copy];
    NSInteger code = self.statusCode;
    self.connection = nil;
    if (self.doneSem) dispatch_semaphore_signal(self.doneSem);
    if (cb) {
        dispatch_async(dispatch_get_main_queue(), ^{
            cb(code, outData, nil);
        });
    }
}

- (void)connection:(NSURLConnection *)connection didFailWithError:(NSError *)error {
    CKHTTPCompletion cb = nil;
    @synchronized(self) {
        if (self.finished) return;
        self.finished = YES;
        cb = self.completion;
        self.completion = nil;
    }
    self.connection = nil;
    if ([CKHTTPClient isTLSError:error]) {
        [[CKHTTPClient sharedClient] notifyTLSFailureWithError:error];
    }
    if (self.doneSem) dispatch_semaphore_signal(self.doneSem);
    if (cb) {
        dispatch_async(dispatch_get_main_queue(), ^{
            cb(0, nil, error);
        });
    }
}

@end

@implementation CKHTTPClient

+ (instancetype)sharedClient {
    static CKHTTPClient *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKHTTPClient alloc] init];
    });
    return shared;
}

+ (NSString *)userAgentString {
    return @"Check-iOS6/1.0 (+https://github.com/check-ios6)";
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _restQueue = dispatch_queue_create("com.check.api.rest", DISPATCH_QUEUE_SERIAL);
        _tlsFixDetected = [self probeTLSFixInstalled];
    }
    return self;
}

- (BOOL)probeTLSFixInstalled {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray *paths = @[
        @"/Library/MobileSubstrate/DynamicLibraries/TLSFix.dylib",
        @"/Library/MobileSubstrate/DynamicLibraries/tlsfix.dylib",
        @"/usr/lib/libtlsfix.dylib"
    ];
    for (NSString *p in paths) {
        if ([fm fileExistsAtPath:p]) return YES;
    }
    // Also check if running on iOS 9+ where TLS 1.2+ is native (e.g. testing)
    if (NSClassFromString(@"NSURLSessionConfiguration") != nil) return YES;
    return NO;
}

+ (BOOL)isTLSError:(NSError *)error {
    if (!error) return NO;
    if ([error.domain isEqualToString:NSURLErrorDomain]) {
        switch (error.code) {
            case NSURLErrorSecureConnectionFailed:
            case NSURLErrorServerCertificateHasBadDate:
            case NSURLErrorServerCertificateUntrusted:
            case NSURLErrorServerCertificateHasUnknownRoot:
            case NSURLErrorServerCertificateNotYetValid:
            case NSURLErrorClientCertificateRejected:
            case NSURLErrorClientCertificateRequired:
                return YES;
            default:
                break;
        }
    }
    NSString *desc = [[error localizedDescription] lowercaseString];
    return ([desc rangeOfString:@"ssl"].location != NSNotFound ||
            [desc rangeOfString:@"tls"].location != NSNotFound ||
            [desc rangeOfString:@"certificate"].location != NSNotFound);
}

- (void)notifyTLSFailureWithError:(NSError *)error {
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:CKTLSFailureNotification
                                                            object:self
                                                          userInfo:error ? @{@"error": error} : nil];
        if (!self.tlsAlertShown) {
            self.tlsAlertShown = YES;
            NSString *msg = [NSString stringWithFormat:
                             @"Secure TLS connection to lichess.org failed (%@).\n\n"
                             @"On iOS 6, please ensure TLSFix and updated Root Certificates (ISRG Root X1 / DigiCert) are installed.",
                             error.localizedDescription ?: @"TLS error"];
            [CKAlert showAlertWithTitle:@"TLS / Certificate Error"
                                message:msg
                            cancelTitle:@"OK"
                           confirmTitle:nil
                             completion:nil];
        }
    });
}

- (void)resetTLSAlertShown {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.tlsAlertShown = NO;
    });
}

- (NSTimeInterval)rateLimitRemainingSeconds {
    @synchronized(self) {
        NSTimeInterval rem = self.rateLimitPauseUntil - [NSDate timeIntervalSinceReferenceDate];
        return rem > 0 ? rem : 0;
    }
}

- (void)triggerRateLimitPause:(NSTimeInterval)seconds {
    @synchronized(self) {
        NSTimeInterval until = [NSDate timeIntervalSinceReferenceDate] + seconds;
        if (until > self.rateLimitPauseUntil) {
            self.rateLimitPauseUntil = until;
        }
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:CKRateLimitDidTriggerNotification object:self];
    });
}

- (NSMutableURLRequest *)buildRequestWithURL:(NSString *)urlString method:(NSString *)method timeout:(NSTimeInterval)timeout {
    NSURL *url = [NSURL URLWithString:urlString];
    Class reqCls = NSClassFromString(@"NSMutableURLRequest");
    NSMutableURLRequest *req = [reqCls requestWithURL:url
                                          cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                      timeoutInterval:(timeout > 0 ? timeout : 30.0)];
    req.HTTPMethod = method;
    [req setValue:[CKHTTPClient userAgentString] forHTTPHeaderField:@"User-Agent"];
    NSString *tok = self.bearerToken;
    NSString *host = [url.host lowercaseString];
    BOOL isLichessHTTPS = ([[url.scheme lowercaseString] isEqualToString:@"https"] &&
                           ([host isEqualToString:@"lichess.org"] || [host hasSuffix:@".lichess.org"]));
    if (tok.length > 0 && isLichessHTTPS) {
        [req setValue:[NSString stringWithFormat:@"Bearer %@", tok] forHTTPHeaderField:@"Authorization"];
    }
    return req;
}

- (CKHTTPRequestHandle *)enqueueRequest:(NSMutableURLRequest *)req completion:(CKHTTPCompletion)completion {
    CKHTTPRequestOp *op = [[CKHTTPRequestOp alloc] init];
    op.request = req;
    op.doneSem = dispatch_semaphore_create(0);
    op.completion = ^(NSInteger statusCode, NSData *data, NSError *error) {
        if (statusCode == 429) {
            [self triggerRateLimitPause:65.0];
        }
        if (completion) completion(statusCode, data, error);
    };
    CKHTTPRequestHandle *handle = [[CKHTTPRequestHandle alloc] initWithOp:op];

    dispatch_async(_restQueue, ^{
        if (op.cancelled) {
            return;
        }
        NSTimeInterval wait = [self rateLimitRemainingSeconds];
        if (wait > 0.0) {
            [NSThread sleepForTimeInterval:MIN(wait, 65.0)];
        }
        if (op.cancelled) {
            return;
        }

        // Schedule NSURLConnection on main runloop so delegate callbacks fire reliably
        dispatch_async(dispatch_get_main_queue(), ^{
            if (op.cancelled || op.finished) return;
            Class connCls = NSClassFromString(@"NSURLConnection");
            op.connection = [[connCls alloc] initWithRequest:req delegate:op startImmediately:YES];
            if (!op.connection) {
                NSError *err = [NSError errorWithDomain:@"CKHTTPClient"
                                                   code:-1
                                               userInfo:@{NSLocalizedDescriptionKey: @"Failed to create NSURLConnection"}];
                [op cancelWithError:err];
            }
        });

        // Enforce max 1 in-flight REST request at a time, and cancel on semaphore timeout
        NSTimeInterval semWaitSec = req.timeoutInterval + 5.0;
        long r = dispatch_semaphore_wait(op.doneSem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(semWaitSec * NSEC_PER_SEC)));
        if (r != 0) {
            NSError *timeoutErr = [NSError errorWithDomain:@"CKHTTPClient"
                                                      code:-2
                                                  userInfo:@{NSLocalizedDescriptionKey: @"Request timed out"}];
            [op cancelWithError:timeoutErr];
        }
    });

    return handle;
}

- (CKHTTPRequestHandle *)getURL:(NSString *)urlString completion:(CKHTTPCompletion)completion {
    return [self getURL:urlString acceptNDJSON:NO timeout:30.0 completion:completion];
}

- (CKHTTPRequestHandle *)getURL:(NSString *)urlString acceptNDJSON:(BOOL)ndjson completion:(CKHTTPCompletion)completion {
    return [self getURL:urlString acceptNDJSON:ndjson timeout:30.0 completion:completion];
}

- (CKHTTPRequestHandle *)getURL:(NSString *)urlString acceptNDJSON:(BOOL)ndjson timeout:(NSTimeInterval)timeout completion:(CKHTTPCompletion)completion {
    NSMutableURLRequest *req = [self buildRequestWithURL:urlString method:@"GET" timeout:timeout];
    if (ndjson) {
        [req setValue:@"application/x-ndjson" forHTTPHeaderField:@"Accept"];
    }
    return [self enqueueRequest:req completion:completion];
}

- (CKHTTPRequestHandle *)getJSON:(NSString *)urlString completion:(CKJSONCompletion)completion {
    return [self getJSON:urlString timeout:30.0 completion:completion];
}

- (CKHTTPRequestHandle *)getJSON:(NSString *)urlString timeout:(NSTimeInterval)timeout completion:(CKJSONCompletion)completion {
    return [self getURL:urlString acceptNDJSON:NO timeout:timeout completion:^(NSInteger statusCode, NSData *data, NSError *error) {
        if (error) {
            if (completion) completion(statusCode, nil, error);
            return;
        }
        NSError *jsonErr = nil;
        id obj = data.length > 0 ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr] : nil;
        NSError *outErr = nil;
        if (statusCode < 200 || statusCode >= 300) {
            outErr = [NSError errorWithDomain:@"CKHTTPClient"
                                         code:statusCode
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"HTTP %ld", (long)statusCode]}];
        } else {
            outErr = jsonErr;
        }
        if (completion) completion(statusCode, obj, outErr);
    }];
}

- (CKHTTPRequestHandle *)postURL:(NSString *)urlString formParams:(NSDictionary *)params completion:(CKJSONCompletion)completion {
    NSMutableArray *parts = [NSMutableArray array];
    for (NSString *k in params) {
        NSString *v = [NSString stringWithFormat:@"%@", params[k]];
        [parts addObject:[NSString stringWithFormat:@"%@=%@", CKPercentEncodeValue(k), CKPercentEncodeValue(v)]];
    }
    NSData *body = [[parts componentsJoinedByString:@"&"] dataUsingEncoding:NSUTF8StringEncoding];
    return [self postURL:urlString rawBody:body contentType:@"application/x-www-form-urlencoded" completion:^(NSInteger statusCode, NSData *data, NSError *error) {
        if (error) {
            if (completion) completion(statusCode, nil, error);
            return;
        }
        NSError *jsonErr = nil;
        id obj = (data.length > 0) ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr] : nil;
        NSError *outErr = nil;
        if (statusCode < 200 || statusCode >= 300) {
            outErr = [NSError errorWithDomain:@"CKHTTPClient"
                                         code:statusCode
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"HTTP %ld", (long)statusCode]}];
        } else {
            outErr = jsonErr;
        }
        if (completion) completion(statusCode, obj, outErr);
    }];
}

- (CKHTTPRequestHandle *)postURL:(NSString *)urlString jsonBody:(id)jsonObj completion:(CKJSONCompletion)completion {
    NSData *body = jsonObj ? [NSJSONSerialization dataWithJSONObject:jsonObj options:0 error:nil] : nil;
    return [self postURL:urlString rawBody:body contentType:@"application/json" completion:^(NSInteger statusCode, NSData *data, NSError *error) {
        if (error) {
            if (completion) completion(statusCode, nil, error);
            return;
        }
        NSError *jsonErr = nil;
        id obj = (data.length > 0) ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr] : nil;
        NSError *outErr = nil;
        if (statusCode < 200 || statusCode >= 300) {
            outErr = [NSError errorWithDomain:@"CKHTTPClient"
                                         code:statusCode
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"HTTP %ld", (long)statusCode]}];
        } else {
            outErr = jsonErr;
        }
        if (completion) completion(statusCode, obj, outErr);
    }];
}

- (CKHTTPRequestHandle *)postURL:(NSString *)urlString rawBody:(NSData *)body contentType:(NSString *)contentType completion:(CKHTTPCompletion)completion {
    NSMutableURLRequest *req = [self buildRequestWithURL:urlString method:@"POST" timeout:30.0];
    if (contentType.length > 0) [req setValue:contentType forHTTPHeaderField:@"Content-Type"];
    req.HTTPBody = body;
    return [self enqueueRequest:req completion:completion];
}

@end
