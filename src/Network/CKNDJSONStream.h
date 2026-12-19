#import <Foundation/Foundation.h>

typedef void (^CKNDJSONObjectBlock)(NSDictionary *jsonObject);
typedef void (^CKNDJSONErrorBlock)(NSError *error, NSInteger statusCode);

@interface CKNDJSONStream : NSObject

@property (nonatomic, copy, readonly) NSString *urlString;
@property (atomic, assign, readonly, getter=isActive) BOOL active;
@property (nonatomic, assign) BOOL highPriority; // Event & Board Game streams = YES; TV/Broadcast = NO
@property (nonatomic, assign) BOOL autoReconnect;

+ (NSInteger)activeLichessStreamCount;

- (instancetype)initWithURL:(NSString *)urlString
                     method:(NSString *)method
                   formBody:(NSDictionary *)formParams
              objectHandler:(CKNDJSONObjectBlock)objectHandler
               errorHandler:(CKNDJSONErrorBlock)errorHandler;

- (void)start;
- (void)stop;

@end
