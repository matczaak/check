#import "CKSoundManager.h"
#import "CKThemeManager.h"
#import <AudioToolbox/AudioToolbox.h>
#import <AVFoundation/AVFoundation.h>

@interface CKSoundManager () {
    SystemSoundID _soundIDs[6];
    BOOL _loaded[6];
    NSString *_loadedPack;
    dispatch_queue_t _audioQueue;
}
@end

@implementation CKSoundManager

+ (instancetype)sharedManager {
    static CKSoundManager *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKSoundManager alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _audioQueue = dispatch_queue_create("com.check.sound", DISPATCH_QUEUE_SERIAL);
        [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryAmbient error:nil];
        [self reloadSounds];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(themeDidChange)
                                                     name:CKThemeDidChangeNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self disposeAllSync];
}

- (void)themeDidChange {
    NSString *pack = [[CKThemeManager sharedManager] soundPack];
    dispatch_async(_audioQueue, ^{
        if ((pack == self->_loadedPack) || [pack isEqualToString:self->_loadedPack]) {
            return;
        }
        [self reloadSoundsOnQueueWithPack:pack];
    });
}

- (void)disposeAllSync {
    for (int i = 0; i < 6; ++i) {
        if (_loaded[i]) {
            AudioServicesDisposeSystemSoundID(_soundIDs[i]);
            _soundIDs[i] = 0;
            _loaded[i] = NO;
        }
    }
    _loadedPack = nil;
}

- (void)reloadSoundsOnQueueWithPack:(NSString *)pack {
    [self disposeAllSync];
    _loadedPack = [pack copy];
    if (!pack || [pack isEqualToString:@"silent"]) return;

    NSString *resPath = [[NSBundle mainBundle] resourcePath];
    NSArray *names = @[@"move", @"capture", @"castle", @"check", @"lowtime", @"gameover"];
    for (int i = 0; i < 6; ++i) {
        NSString *subpath = [NSString stringWithFormat:@"Sounds/%@/%@.caf", pack, names[i]];
        NSString *path = [resPath stringByAppendingPathComponent:subpath];
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
            NSURL *url = [NSURL fileURLWithPath:path];
            OSStatus st = AudioServicesCreateSystemSoundID((__bridge CFURLRef)url, &_soundIDs[i]);
            _loaded[i] = (st == kAudioServicesNoError);
        }
    }
}

- (void)reloadSounds {
    NSString *pack = [[CKThemeManager sharedManager] soundPack];
    dispatch_sync(_audioQueue, ^{
        [self reloadSoundsOnQueueWithPack:pack];
    });
}

- (void)playSound:(CKSoundEffect)effect {
    if (effect < 0 || effect >= 6) return;
    if ([[[CKThemeManager sharedManager] soundPack] isEqualToString:@"silent"]) return;
    dispatch_async(_audioQueue, ^{
        if (self->_loaded[effect]) {
            AudioServicesPlaySystemSound(self->_soundIDs[effect]);
        }
    });
}

@end
