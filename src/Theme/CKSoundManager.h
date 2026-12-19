#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, CKSoundEffect) {
    CKSoundMove = 0,
    CKSoundCapture = 1,
    CKSoundCastle = 2,
    CKSoundCheck = 3,
    CKSoundLowTime = 4,
    CKSoundGameOver = 5
};

@interface CKSoundManager : NSObject

+ (instancetype)sharedManager;
- (void)playSound:(CKSoundEffect)effect;
- (void)reloadSounds;

@end
