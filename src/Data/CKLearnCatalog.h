#import <Foundation/Foundation.h>

@interface CKLearnStage : NSObject
@property (nonatomic, copy) NSString *prompt;
@property (nonatomic, copy) NSString *hint;
@property (nonatomic, copy) NSString *explanation;
@property (nonatomic, copy) NSString *fen;
@property (nonatomic, assign) BOOL flipped;
@property (nonatomic, copy) NSArray *solutionUCI;      // e.g. @[@"e2e4"] or multi-move @[player, reply, player] or @[@"#mate"]
@property (nonatomic, copy) NSArray *guideArrows;      // NSArray of @[@"e2", @"e4"]
@property (nonatomic, copy) NSArray *highlightSquares; // NSArray of @"e4"
@end

@interface CKLearnLesson : NSObject
@property (nonatomic, copy) NSString *lessonId;
@property (nonatomic, copy) NSString *chapter;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *difficulty;
@property (nonatomic, copy) NSArray *stages; // NSArray<CKLearnStage *>
@end

@interface CKLearnDrill : NSObject
@property (nonatomic, copy) NSString *drillId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *fen;
@property (nonatomic, assign) NSInteger playerColor; // 0 = White, 1 = Black
@property (nonatomic, assign) NSInteger stockfishElo;
@end

@interface CKLearnOpening : NSObject
@property (nonatomic, copy) NSString *openingId;
@property (nonatomic, copy) NSString *eco;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) BOOL flipped;
@property (nonatomic, copy) NSArray *uciMoves;  // NSArray<NSString *>
@property (nonatomic, copy) NSArray *moveNotes; // NSArray<NSString *> (same length as uciMoves)
@end

@interface CKPracticeChapter : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *fen;
@property (nonatomic, assign) BOOL flipped;
@property (nonatomic, copy) NSString *goalType; // mate, mateIn, drawIn, equalIn, evalIn, promotion
@property (nonatomic, assign) NSInteger goalCP;
@property (nonatomic, assign) NSInteger goalMoves;
@property (nonatomic, copy) NSString *comment;
@property (nonatomic, copy) NSArray *guideArrows;
@property (nonatomic, copy) NSArray *highlightSquares;
- (NSString *)goalDescription;
@end

@interface CKPracticeStudy : NSObject
@property (nonatomic, copy) NSString *studyId;
@property (nonatomic, copy) NSString *section;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSArray *chapters; // NSArray<CKPracticeChapter *>
@end

@interface CKLearnCatalog : NSObject

+ (NSArray *)allChapters; // NSArray<NSString *>
+ (NSArray *)lessonsForChapter:(NSString *)chapter;
+ (NSArray *)allLessons;

// Official Lichess /practice studies (bundled from lichess_practice.json)
+ (NSArray *)allPracticeSections; // NSArray<NSString *>
+ (NSArray *)practiceStudiesForSection:(NSString *)section;
+ (NSArray *)allPracticeStudies;
+ (BOOL)isPracticeChapterDone:(NSString *)studyId index:(NSInteger)chapterIndex;
+ (void)markPracticeChapterDone:(NSString *)studyId index:(NSInteger)chapterIndex;
+ (NSInteger)completedCountForPracticeStudy:(CKPracticeStudy *)study;
+ (NSInteger)firstIncompleteIndexForPracticeStudy:(CKPracticeStudy *)study;
+ (NSInteger)totalPracticeChaptersCompleted;
+ (NSInteger)totalPracticeChaptersCount;

+ (CKLearnLesson *)nextRecommendedLesson;
+ (CKLearnLesson *)lessonAfterLesson:(CKLearnLesson *)lesson;

+ (NSArray *)allEndgameDrills;
+ (NSArray *)allOpenings;

// Progress persistence
+ (NSInteger)starsForLessonId:(NSString *)lessonId;
+ (void)saveStars:(NSInteger)stars forLessonId:(NSString *)lessonId;
+ (NSInteger)completedLessonCount;
+ (NSInteger)totalStarsEarned;
+ (NSInteger)totalStarsAvailable;

+ (NSInteger)bestCoordinateScore;
+ (void)saveBestCoordinateScore:(NSInteger)score;

// Square helper
+ (NSInteger)squareIndexFromAlgebraic:(NSString *)alg;
+ (NSString *)algebraicFromSquareIndex:(NSInteger)sq;

@end
