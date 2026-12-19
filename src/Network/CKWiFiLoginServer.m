#import "CKWiFiLoginServer.h"
#import "CKAuthManager.h"

#include <arpa/inet.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <netinet/in.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <unistd.h>
#import <UIKit/UIKit.h>

@interface CKWiFiLoginServer () {
    int _listenFD;
    volatile BOOL _running;
}
@property (nonatomic, copy, readwrite) NSString *serverURL;
@property (nonatomic, copy) void (^loginCallback)(BOOL success, NSString *usernameOrError);
@property (nonatomic, strong) dispatch_queue_t serverQueue;
@end

@implementation CKWiFiLoginServer

- (instancetype)init {
    self = [super init];
    if (self) {
        _listenFD = -1;
        _serverQueue = dispatch_queue_create("pl.kacper.check.wifilogin", DISPATCH_QUEUE_SERIAL);
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(stop)
                                                     name:UIApplicationWillTerminateNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self stop];
}

- (BOOL)isRunning {
    return _running;
}

+ (NSString *)localWiFiIPAddress {
    NSString *address = nil;
    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces) == 0) {
        for (struct ifaddrs *ifa = interfaces; ifa != NULL; ifa = ifa->ifa_next) {
            if (!ifa->ifa_addr || ifa->ifa_addr->sa_family != AF_INET) continue;
            if (!(ifa->ifa_flags & IFF_UP) || (ifa->ifa_flags & IFF_LOOPBACK)) continue;
            NSString *name = [NSString stringWithUTF8String:ifa->ifa_name];
            char buf[INET_ADDRSTRLEN] = {0};
            struct sockaddr_in *sin = (struct sockaddr_in *)ifa->ifa_addr;
            if (inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf))) {
                NSString *ip = [NSString stringWithUTF8String:buf];
                if ([name isEqualToString:@"en0"]) {
                    address = ip;
                    break;
                }
                if (!address) address = ip;
            }
        }
        freeifaddrs(interfaces);
    }
    return address;
}

- (BOOL)startWithCompletion:(void (^)(BOOL success, NSString *usernameOrError))onLogin {
    [self stop];
    NSString *ip = [CKWiFiLoginServer localWiFiIPAddress];
    if (ip.length == 0) return NO;

    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return NO;

    int yes = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof(yes));

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_ANY);
    addr.sin_port = htons(80);

    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        addr.sin_port = htons(8765);
        if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
            addr.sin_port = 0; // Fallback to any available port
            if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
                close(fd);
                return NO;
            }
        }
    }

    if (listen(fd, 8) < 0) {
        close(fd);
        return NO;
    }

    struct sockaddr_in bound;
    socklen_t blen = sizeof(bound);
    uint16_t port = 80;
    if (getsockname(fd, (struct sockaddr *)&bound, &blen) == 0) {
        port = ntohs(bound.sin_port);
    }

    _listenFD = fd;
    _running = YES;
    self.loginCallback = onLogin;
    self.serverURL = (port == 80)
        ? [NSString stringWithFormat:@"http://%@", ip]
        : [NSString stringWithFormat:@"http://%@:%u", ip, (unsigned)port];

    __weak typeof(self) weakSelf = self;
    dispatch_async(_serverQueue, ^{
        [weakSelf acceptLoopWithFD:fd];
    });
    return YES;
}

- (void)stop {
    int fd = -1;
    @synchronized(self) {
        _running = NO;
        fd = _listenFD;
        _listenFD = -1;
    }
    if (fd >= 0) {
        shutdown(fd, SHUT_RDWR);
        close(fd);
    }
    self.serverURL = nil;
    self.loginCallback = nil;
}

- (void)acceptLoopWithFD:(int)listenFD {
    while (_running) {
        int currentFD = -1;
        @synchronized(self) {
            currentFD = _listenFD;
        }
        if (currentFD != listenFD || listenFD < 0) break;

        fd_set rfds;
        FD_ZERO(&rfds);
        FD_SET(listenFD, &rfds);
        struct timeval tv;
        tv.tv_sec = 0;
        tv.tv_usec = 250000; // 250ms poll so shutdown is always prompt and clean
        int ready = select(listenFD + 1, &rfds, NULL, NULL, &tv);
        if (ready < 0) break;
        if (ready == 0) continue;

        if (!_running) break;
        struct sockaddr_in cli;
        socklen_t clen = sizeof(cli);
        int cfd = accept(listenFD, (struct sockaddr *)&cli, &clen);
        if (cfd < 0) break;

        int one = 1;
        setsockopt(cfd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof(one));
        struct timeval stv;
        stv.tv_sec = 3;
        stv.tv_usec = 0;
        setsockopt(cfd, SOL_SOCKET, SO_SNDTIMEO, &stv, sizeof(stv));

        [self handleClientFD:cfd];
        shutdown(cfd, SHUT_RDWR);
        close(cfd);
    }
}

- (void)sendHTTPResponse:(int)cfd status:(NSString *)status html:(NSString *)html {
    NSData *body = [html dataUsingEncoding:NSUTF8StringEncoding];
    NSString *hdr = [NSString stringWithFormat:
                     @"HTTP/1.1 %@\r\n"
                     @"Content-Type: text/html; charset=utf-8\r\n"
                     @"Content-Length: %lu\r\n"
                     @"Connection: close\r\n\r\n",
                     status, (unsigned long)body.length];
    NSData *hdrData = [hdr dataUsingEncoding:NSUTF8StringEncoding];
    send(cfd, hdrData.bytes, hdrData.length, 0);
    if (body.length > 0) {
        send(cfd, body.bytes, body.length, 0);
    }
}

+ (NSString *)htmlPageWithMessage:(NSString *)msg isError:(BOOL)isError done:(BOOL)done {
    NSString *tokenURL = @"https://lichess.org/account/oauth/token/create?description=Check+iOS6"
                         @"&scopes%5B%5D=board:play"
                         @"&scopes%5B%5D=challenge:read"
                         @"&scopes%5B%5D=challenge:write"
                         @"&scopes%5B%5D=puzzle:read"
                         @"&scopes%5B%5D=puzzle:write"
                         @"&scopes%5B%5D=study:read"
                         @"&scopes%5B%5D=follow:read"
                         @"&scopes%5B%5D=follow:write";
    NSString *banner = @"";
    if (msg.length > 0) {
        NSString *bg = isError ? @"#5c2018" : @"#254a32";
        banner = [NSString stringWithFormat:@"<div class='msg' style='background:%@'>%@</div>", bg, msg];
    }
    NSString *bodySection = done
        ? @"<p class='sub'>Your iOS 6 device is now signed in. You may close this tab.</p>"
        : [NSString stringWithFormat:
           @"<p class='sub'><strong>Step 1:</strong> Click the button below. All needed permissions are already pre-selected &mdash; just scroll to the bottom and click <strong>Submit</strong>.</p>"
           @"<a class='btn primary' href='%@' target='_blank' rel='noopener'>Open Lichess (Pre-Selected) &#8599;</a>"
           @"<p class='sub'><strong>Step 2:</strong> Copy the <code>lip_...</code> token shown on Lichess and paste it below.</p>"
           @"<form method='POST' action='/token'>"
           @"<input type='text' name='token' placeholder='Paste lip_... token here' autocomplete='off' required />"
           @"<button class='btn' type='submit'>Sign In on iOS Device</button>"
           @"</form>", tokenURL];

    return [NSString stringWithFormat:
            @"<!doctype html><html><head><meta charset='utf-8'>"
            @"<meta name='viewport' content='width=device-width,initial-scale=1'>"
            @"<title>check — wi-fi sign in</title>"
            @"<style>"
            @"body{margin:0;padding:24px;background:#231710;color:#f5ede0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Helvetica,Arial,sans-serif;display:flex;justify-content:center;align-items:center;min-height:90vh;}"
            @".card{max-width:420px;width:100%%;background:#2e1f17;border:1px solid #4d3628;border-radius:12px;padding:28px;box-shadow:0 12px 32px rgba(0,0,0,.45);}"
            @"h1{margin:0 0 8px;font-family:Georgia,serif;font-size:26px;color:#c89b54;font-weight:700;}"
            @".sub{margin:0 0 20px;font-size:14px;line-height:1.5;color:#cbb7a1;}"
            @".msg{padding:12px 14px;border-radius:8px;margin-bottom:16px;font-size:14px;}"
            @"a.btn,button.btn{display:block;width:100%%;box-sizing:border-box;text-align:center;text-decoration:none;padding:12px 16px;border-radius:8px;font-size:15px;font-weight:600;border:none;cursor:pointer;margin-bottom:14px;}"
            @".primary{background:#c89b54;color:#1f140a;}"
            @"button.btn{background:#473225;color:#f5ede0;border:1px solid #6b4e3b;}"
            @"input{width:100%%;box-sizing:border-box;padding:12px;border-radius:8px;border:1px solid #5a4030;background:#1a100a;color:#f5ede0;font-size:14px;margin-bottom:12px;}"
            @"</style></head><body><div class='card'><h1>check</h1>%@%@</div></body></html>",
            banner, bodySection];
}

- (void)handleClientFD:(int)cfd {
    struct timeval tv;
    tv.tv_sec = 3;
    tv.tv_usec = 0;
    setsockopt(cfd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));

    NSMutableData *reqData = [NSMutableData data];
    char buf[2048];
    ssize_t n = 0;
    NSInteger expectedTotal = -1;
    while ((n = recv(cfd, buf, sizeof(buf), 0)) > 0) {
        [reqData appendBytes:buf length:(NSUInteger)n];
        if (reqData.length > 16384) break;
        NSString *soFar = [[NSString alloc] initWithData:reqData encoding:NSUTF8StringEncoding];
        NSRange sep = [soFar rangeOfString:@"\r\n\r\n"];
        if (sep.location != NSNotFound) {
            if (expectedTotal < 0) {
                NSString *hdrs = [soFar substringToIndex:sep.location];
                NSInteger cl = 0;
                for (NSString *line in [hdrs componentsSeparatedByString:@"\r\n"]) {
                    if ([[line lowercaseString] hasPrefix:@"content-length:"]) {
                        cl = [[line substringFromIndex:15] integerValue];
                        break;
                    }
                }
                expectedTotal = (NSInteger)(sep.location + 4) + cl;
            }
            if ((NSInteger)reqData.length >= expectedTotal) break;
        }
    }

    NSString *req = [[NSString alloc] initWithData:reqData encoding:NSUTF8StringEncoding] ?: @"";
    if ([req hasPrefix:@"POST /token"]) {
        NSRange sep = [req rangeOfString:@"\r\n\r\n"];
        NSString *body = (sep.location != NSNotFound) ? [req substringFromIndex:sep.location + 4] : @"";
        NSString *token = nil;
        for (NSString *pair in [body componentsSeparatedByString:@"&"]) {
            NSRange eq = [pair rangeOfString:@"="];
            if (eq.location != NSNotFound) {
                NSString *k = [pair substringToIndex:eq.location];
                if ([k isEqualToString:@"token"]) {
                    NSString *raw = [[pair substringFromIndex:eq.location + 1] stringByReplacingOccurrencesOfString:@"+" withString:@" "];
                    token = [raw stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding] ?: raw;
                    token = [token stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                    break;
                }
            }
        }

        if (token.length == 0) {
            [self sendHTTPResponse:cfd status:@"400 Bad Request" html:[CKWiFiLoginServer htmlPageWithMessage:@"Please paste a valid Lichess token." isError:YES done:NO]];
            return;
        }

        __block BOOL ok = NO;
        __block NSString *resultMsg = @"Timed out validating token.";
        dispatch_semaphore_t sem = dispatch_semaphore_create(0);
        dispatch_async(dispatch_get_main_queue(), ^{
            [[CKAuthManager sharedManager] signInWithPersonalToken:token completion:^(BOOL success, NSString *errorMessage) {
                ok = success;
                resultMsg = success ? ([[CKAuthManager sharedManager] username] ?: @"Player") : (errorMessage ?: @"Invalid token");
                dispatch_semaphore_signal(sem);
            }];
        });
        dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(12.0 * NSEC_PER_SEC)));

        if (ok) {
            NSString *msg = [NSString stringWithFormat:@"Signed in as %@!", resultMsg];
            [self sendHTTPResponse:cfd status:@"200 OK" html:[CKWiFiLoginServer htmlPageWithMessage:msg isError:NO done:YES]];
            void (^cb)(BOOL, NSString *) = self.loginCallback;
            dispatch_async(dispatch_get_main_queue(), ^{
                [self stop];
                if (cb) cb(YES, resultMsg);
            });
        } else {
            NSString *msg = [NSString stringWithFormat:@"Sign-in failed: %@", resultMsg];
            [self sendHTTPResponse:cfd status:@"401 Unauthorized" html:[CKWiFiLoginServer htmlPageWithMessage:msg isError:YES done:NO]];
        }
    } else {
        [self sendHTTPResponse:cfd status:@"200 OK" html:[CKWiFiLoginServer htmlPageWithMessage:nil isError:NO done:NO]];
    }
}

@end
