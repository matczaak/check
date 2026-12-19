#import <UIKit/UIKit.h>

@interface CKAnalysisVC : UIViewController

- (void)loadFEN:(NSString *)fen chess960:(BOOL)chess960;
- (void)loadPGN:(NSString *)pgnText;

@end
