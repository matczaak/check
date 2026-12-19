#import <Foundation/Foundation.h>

@interface CKWiFiLoginServer : NSObject

@property (nonatomic, assign, readonly) BOOL isRunning;
@property (nonatomic, copy, readonly) NSString *serverURL;

- (BOOL)startWithCompletion:(void (^)(BOOL success, NSString *usernameOrError))onLogin;
- (void)stop;

@end
