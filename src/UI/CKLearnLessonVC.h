#import <UIKit/UIKit.h>
#import "CKLearnCatalog.h"

@interface CKLearnLessonVC : UIViewController

- (instancetype)initWithLesson:(CKLearnLesson *)lesson;
- (instancetype)initWithOpening:(CKLearnOpening *)opening;

@end
