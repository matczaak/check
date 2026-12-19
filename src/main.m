#import <UIKit/UIKit.h>
#import "CKAppDelegate.h"
#include <execinfo.h>
#include <signal.h>
#include <stdio.h>
#include <unistd.h>
#include <fcntl.h>
#include <string.h>

static char gCrashLogPath[1024] = {0};
static volatile sig_atomic_t gUncaughtExceptionLogged = 0;

static void ck_write_str(int fd, const char *s) {
    size_t len = 0;
    while (s[len] != '\0') ++len;
    if (len > 0) (void)write(fd, s, len);
}

static void ck_write_int(int fd, int v) {
    char buf[16];
    int i = 0;
    unsigned int uv;
    if (v < 0) {
        (void)write(fd, "-", 1);
        uv = (unsigned int)(-(v + 1)) + 1U;
    } else {
        uv = (unsigned int)v;
    }
    do {
        buf[i++] = (char)('0' + (uv % 10));
        uv /= 10;
    } while (uv > 0);
    while (i > 0) (void)write(fd, &buf[--i], 1);
}

static void CKWriteCrashSignal(int sig) {
    if (gCrashLogPath[0] != '\0' && !(sig == SIGABRT && gUncaughtExceptionLogged)) {
        int fd = open(gCrashLogPath, O_WRONLY | O_CREAT | O_TRUNC, 0644);
        if (fd >= 0) {
            ck_write_str(fd, "Check crashed with signal ");
            ck_write_int(fd, sig);
            ck_write_str(fd, "\n");
            void *frames[64];
            int count = backtrace(frames, 64);
            backtrace_symbols_fd(frames, count, fd);
            close(fd);
        }
    }
    signal(sig, SIG_DFL);
    raise(sig);
}

static void CKUncaughtExceptionHandler(NSException *exception) {
    if (gCrashLogPath[0] != '\0') {
        gUncaughtExceptionLogged = 1;
        NSString *report = [NSString stringWithFormat:@"Uncaught Exception: %@\nReason: %@\nStack:\n%@\n",
                            exception.name, exception.reason, [exception callStackSymbols]];
        [report writeToFile:[NSString stringWithUTF8String:gCrashLogPath]
                 atomically:YES
                   encoding:NSUTF8StringEncoding
                      error:nil];
    }
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
        if (docs.count > 0) {
            NSString *logPath = [docs[0] stringByAppendingPathComponent:@"Check_crash.log"];
            strlcpy(gCrashLogPath, logPath.UTF8String, sizeof(gCrashLogPath));
        }
        NSSetUncaughtExceptionHandler(&CKUncaughtExceptionHandler);
        signal(SIGABRT, CKWriteCrashSignal);
        signal(SIGSEGV, CKWriteCrashSignal);
        signal(SIGBUS, CKWriteCrashSignal);
        signal(SIGILL, CKWriteCrashSignal);
        signal(SIGFPE, CKWriteCrashSignal);
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([CKAppDelegate class]));
    }
}
