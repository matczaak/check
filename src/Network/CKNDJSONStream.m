#import "CKNDJSONStream.h"
#import "CKHTTPClient.h"

static NSMutableArray *gActiveLichessStreams = nil;
static const NSInteger kMaxConcurrentLichessStreams = 3;

@interface CKNDJSONStream () <NSURLConnectionDataDelegate>
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, copy) NSString *method;
@property (nonatomic, strong) NSDictionary *formParams;
@property (nonatomic, copy) CKNDJSONObjectBlock objectHandler;
@property (nonatomic, copy) CKNDJSONErrorBlock errorHandler;

@property (nonatomic, strong) NSURLConnection *connection;
@property (nonatomic, strong) NSMutableData *lineBuffer;
@property (nonatomic, strong) dispatch_queue_t parseQueue;
@property (nonatomic, assign) NSInteger statusCode;
@property (atomic, assign, readwrite) BOOL active;
@property (nonatomic, assign) NSTimeInterval backoffSeconds;
@end

@implementation CKNDJSONStream

+ (void)initialize {
    if (self == [CKNDJSONStream class]) {
        gActiveLichessStreams = [NSMutableArray array];
    }
}

+ (NSInteger)activeLichessStreamCount {
    @synchronized(gActiveLichessStreams) {
        return (NSInteger)gActiveLichessStreams.count;
    }
}

+ (void)registerStream:(CKNDJSONStream *)stream {
    NSURL *u = [NSURL URLWithString:stream.urlString];
    if (!u.host || [u.host rangeOfString:@"lichess"].location == NSNotFound) return;

    NSMutableArray *evicted = [NSMutableArray array];
    @synchronized(gActiveLichessStreams) {
        if ([gActiveLichessStreams containsObject:stream]) return;
        while (gActiveLichessStreams.count >= kMaxConcurrentLichessStreams) {
            // Evict oldest non-high-priority stream first, else oldest stream
            CKNDJSONStream *candidate = nil;
            for (CKNDJSONStream *s in gActiveLichessStreams) {
                if (!s.highPriority) { candidate = s; break; }
            }
            if (!candidate && gActiveLichessStreams.count > 0) candidate = gActiveLichessStreams[0];
            if (candidate) {
                [evicted addObject:candidate];
                [gActiveLichessStreams removeObject:candidate];
            } else {
                break;
            }
        }
        [gActiveLichessStreams addObject:stream];
    }
    for (CKNDJSONStream *evict in evicted) {
        [evict stop];
    }
}

+ (void)unregisterStream:(CKNDJSONStream *)stream {
    @synchronized(gActiveLichessStreams) {
        [gActiveLichessStreams removeObject:stream];
    }
}

- (instancetype)initWithURL:(NSString *)urlString
                     method:(NSString *)method
                   formBody:(NSDictionary *)formParams
              objectHandler:(CKNDJSONObjectBlock)objectHandler
               errorHandler:(CKNDJSONErrorBlock)errorHandler {
    self = [super init];
    if (self) {
        _urlString = [urlString copy];
        _method = [method ?: @"GET" copy];
        _formParams = formParams;
        _objectHandler = [objectHandler copy];
        _errorHandler = [errorHandler copy];
        _backoffSeconds = 1.0;
        _autoReconnect = YES;
        _lineBuffer = [NSMutableData data];
        _parseQueue = dispatch_queue_create("com.check.ndjson.parse", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (void)dealloc {
    _active = NO;
    _objectHandler = nil;
    _errorHandler = nil;
    NSURLConnection *conn = _connection;
    _connection = nil;
    if (conn) {
        if ([NSThread isMainThread]) {
            [conn cancel];
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                [conn cancel];
            });
        }
    }
}

- (void)start {
    if (self.active) return;
    self.active = YES;
    self.backoffSeconds = 1.0;
    [CKNDJSONStream registerStream:self];
    [self openConnection];
}

- (void)stop {
    self.active = NO;
    self.objectHandler = nil;
    self.errorHandler = nil;
    NSURLConnection *conn = self.connection;
    self.connection = nil;
    if ([NSThread isMainThread]) {
        [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(openConnection) object:nil];
        [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(handleWatchdogTimeout) object:nil];
        if (conn) [conn cancel];
    } else {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (conn) [conn cancel];
            __strong typeof(weakSelf) s = weakSelf;
            if (s) {
                [NSObject cancelPreviousPerformRequestsWithTarget:s selector:@selector(openConnection) object:nil];
                [NSObject cancelPreviousPerformRequestsWithTarget:s selector:@selector(handleWatchdogTimeout) object:nil];
            }
        });
    }
    [CKNDJSONStream unregisterStream:self];
}

- (void)openConnection {
    if (!self.active) return;
    if ([NSThread isMainThread] && self.connection) {
        [self.connection cancel];
        self.connection = nil;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_async(self.parseQueue, ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (s) s.lineBuffer = [NSMutableData data];
    });
    self.statusCode = 0;

    NSURL *url = [NSURL URLWithString:self.urlString];
    Class reqCls = NSClassFromString(@"NSMutableURLRequest");
    NSMutableURLRequest *req = [reqCls requestWithURL:url
                                          cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                      timeoutInterval:120.0];
    req.HTTPMethod = self.method;
    [req setValue:[CKHTTPClient userAgentString] forHTTPHeaderField:@"User-Agent"];
    [req setValue:@"application/x-ndjson" forHTTPHeaderField:@"Accept"];

    NSString *tok = [[CKHTTPClient sharedClient] bearerToken];
    NSString *host = [url.host lowercaseString];
    BOOL isLichessHTTPS = ([[url.scheme lowercaseString] isEqualToString:@"https"] &&
                           ([host isEqualToString:@"lichess.org"] || [host hasSuffix:@".lichess.org"]));
    if (tok.length > 0 && isLichessHTTPS) {
        [req setValue:[NSString stringWithFormat:@"Bearer %@", tok] forHTTPHeaderField:@"Authorization"];
    }

    if (self.formParams.count > 0 && [self.method isEqualToString:@"POST"]) {
        NSMutableArray *parts = [NSMutableArray array];
        for (NSString *k in self.formParams) {
            NSString *v = [NSString stringWithFormat:@"%@", self.formParams[k]];
            [parts addObject:[NSString stringWithFormat:@"%@=%@", CKPercentEncodeValue(k), CKPercentEncodeValue(v)]];
        }
        req.HTTPBody = [[parts componentsJoinedByString:@"&"] dataUsingEncoding:NSUTF8StringEncoding];
        [req setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || !s.active) return;
        if (s.connection) {
            [s.connection cancel];
            s.connection = nil;
        }
        Class connCls = NSClassFromString(@"NSURLConnection");
        s.connection = [[connCls alloc] initWithRequest:req delegate:s startImmediately:YES];
        [s resetWatchdog];
    });
}

- (void)resetWatchdog {
    if (!self.highPriority || !self.active) return;
    if (![NSThread isMainThread]) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s = weakSelf;
            if (s) [s resetWatchdog];
        });
        return;
    }
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(handleWatchdogTimeout) object:nil];
    [self performSelector:@selector(handleWatchdogTimeout) withObject:nil afterDelay:35.0];
}

- (void)cancelWatchdog {
    if ([NSThread isMainThread]) {
        [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(handleWatchdogTimeout) object:nil];
    } else {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s = weakSelf;
            if (s) [NSObject cancelPreviousPerformRequestsWithTarget:s selector:@selector(handleWatchdogTimeout) object:nil];
        });
    }
}

- (void)handleWatchdogTimeout {
    if (!self.active || !self.highPriority) return;
    if (self.connection) {
        [self.connection cancel];
        self.connection = nil;
    }
    [self scheduleReconnect];
}

- (void)scheduleReconnect {
    if (!self.active || !self.autoReconnect) {
        [self stop];
        return;
    }
    NSTimeInterval delay = self.backoffSeconds;
    self.backoffSeconds = MIN(30.0, self.backoffSeconds * 2.0);
    NSTimeInterval rl = [[CKHTTPClient sharedClient] rateLimitRemainingSeconds];
    if (rl > delay) {
        delay = rl;
    }
    [self performSelector:@selector(openConnection) withObject:nil afterDelay:delay];
}

#pragma mark - NSURLConnectionDataDelegate

- (void)connection:(NSURLConnection *)connection didReceiveResponse:(NSURLResponse *)response {
    if (connection != self.connection) return;
    Class httpCls = NSClassFromString(@"NSHTTPURLResponse");
    if (httpCls && [response isKindOfClass:httpCls]) {
        self.statusCode = [(NSHTTPURLResponse *)response statusCode];
        if (self.statusCode == 401 || self.statusCode == 403) {
            self.autoReconnect = NO;
            if (self.errorHandler) {
                NSError *e = [NSError errorWithDomain:@"CKLichess"
                                                 code:self.statusCode
                                             userInfo:@{NSLocalizedDescriptionKey: @"Authentication failed"}];
                self.errorHandler(e, self.statusCode);
            }
            [self stop];
            return;
        }
        if (self.statusCode == 429) {
            [[CKHTTPClient sharedClient] triggerRateLimitPause:65.0];
        }
        if (self.statusCode >= 200 && self.statusCode < 300) {
            self.backoffSeconds = 1.0;
            [self resetWatchdog];
        } else {
            NSError *e = [NSError errorWithDomain:@"CKLichess"
                                             code:self.statusCode
                                         userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"HTTP %ld", (long)self.statusCode]}];
            if (self.errorHandler) {
                self.errorHandler(e, self.statusCode);
            }
            if (self.connection) {
                [self.connection cancel];
                self.connection = nil;
            }
            if (self.statusCode == 400 || self.statusCode == 404) {
                self.autoReconnect = NO;
            }
            [self scheduleReconnect];
            return;
        }
    }
}

- (void)connection:(NSURLConnection *)connection didReceiveData:(NSData *)data {
    if (connection != self.connection || !self.active || data.length == 0) return;
    [self resetWatchdog];
    __weak typeof(self) weakSelf = self;
    dispatch_async(self.parseQueue, ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || !s.active) return;
        [s.lineBuffer appendData:data];

        const uint8_t *bytes = (const uint8_t *)s.lineBuffer.bytes;
        NSUInteger len = s.lineBuffer.length;
        NSUInteger lineStart = 0;

        for (NSUInteger i = 0; i < len; ++i) {
            if (bytes[i] == 0x0A) { // '\n'
                NSUInteger lineLen = i - lineStart;
                if (lineLen > 0) {
                    NSData *lineData = [NSData dataWithBytes:(bytes + lineStart) length:lineLen];
                    [s parseLineDataOnQueue:lineData];
                }
                lineStart = i + 1;
            }
        }

        if (lineStart > 0) {
            NSUInteger rem = len - lineStart;
            if (rem > 0) {
                s.lineBuffer = [NSMutableData dataWithBytes:(bytes + lineStart) length:rem];
            } else {
                s.lineBuffer = [NSMutableData data];
            }
        }
    });
}

- (void)parseLineDataOnQueue:(NSData *)lineData {
    if (!self.active || lineData.length == 0) return;
    NSString *str = [[NSString alloc] initWithData:lineData encoding:NSUTF8StringEncoding];
    NSString *trimmed = [str stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) return;

    NSData *trimmedData = [trimmed dataUsingEncoding:NSUTF8StringEncoding];
    NSError *err = nil;
    id obj = [NSJSONSerialization JSONObjectWithData:trimmedData options:0 error:&err];
    if (!err && [obj isKindOfClass:[NSDictionary class]]) {
        CKNDJSONObjectBlock cb = self.objectHandler;
        if (cb) {
            __weak typeof(self) weakSelf = self;
            dispatch_async(dispatch_get_main_queue(), ^{
                __strong typeof(weakSelf) s = weakSelf;
                if (s && s.active) cb((NSDictionary *)obj);
            });
        }
    }
}

- (void)connectionDidFinishLoading:(NSURLConnection *)connection {
    if (connection != self.connection) return;
    self.connection = nil;
    __weak typeof(self) weakSelf = self;
    dispatch_async(self.parseQueue, ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        if (s.lineBuffer.length > 0) {
            [s parseLineDataOnQueue:s.lineBuffer];
            s.lineBuffer = [NSMutableData data];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s2 = weakSelf;
            if (s2) [s2 scheduleReconnect];
        });
    });
}

- (void)connection:(NSURLConnection *)connection didFailWithError:(NSError *)error {
    if (connection != self.connection) return;
    self.connection = nil;
    if ([CKHTTPClient isTLSError:error]) {
        [[CKHTTPClient sharedClient] notifyTLSFailureWithError:error];
        if (self.errorHandler) {
            self.errorHandler(error, self.statusCode);
        }
        [self stop];
        return;
    }
    if (self.errorHandler) {
        self.errorHandler(error, self.statusCode);
    }
    [self scheduleReconnect];
}

@end
