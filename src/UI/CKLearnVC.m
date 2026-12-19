#import "CKLearnVC.h"
#import "CKLearnCatalog.h"
#import "CKLearnLessonVC.h"
#import "CKPracticeVC.h"
#import "CKLearnCoordinateVC.h"
#import "CKGameVC.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKRootContainerVC.h"
#import <QuartzCore/QuartzCore.h>

@interface CKLearnVC () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) CKLeatherPanel *masteryPanel;
@property (nonatomic, strong) UILabel *academyTitleLabel;
@property (nonatomic, strong) UILabel *progressSummaryLabel;
@property (nonatomic, strong) UIView *progressTrackView;
@property (nonatomic, strong) UIView *progressFillView;
@property (nonatomic, strong) CKBrassButton *continueBtn;

@property (nonatomic, strong) UISegmentedControl *modeSegment; // Lessons | Practice | Drills | Openings
@property (nonatomic, strong) UITableView *tableView;

@property (nonatomic, strong) NSArray *chapters;
@property (nonatomic, strong) NSArray *practiceChapters;
@property (nonatomic, strong) NSArray *drills;
@property (nonatomic, strong) NSArray *openings;
@end

@implementation CKLearnVC

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = CKL(@"Learn");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CKL(@"Learn");

    _chapters = [CKLearnCatalog allChapters];
    _practiceChapters = [CKLearnCatalog allPracticeSections];
    _drills = [CKLearnCatalog allEndgameDrills];
    _openings = [CKLearnCatalog allOpenings];

    // Mastery Header Panel
    _masteryPanel = [[CKLeatherPanel alloc] initWithFrame:CGRectZero];
    [self.view addSubview:_masteryPanel];

    _academyTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _academyTitleLabel.backgroundColor = [UIColor clearColor];
    _academyTitleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:17.0];
    _academyTitleLabel.text = CKL(@"Chess Academy");
    [_masteryPanel addSubview:_academyTitleLabel];

    _progressSummaryLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _progressSummaryLabel.backgroundColor = [UIColor clearColor];
    _progressSummaryLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:11.5] ?: [UIFont boldSystemFontOfSize:11.5];
    [_masteryPanel addSubview:_progressSummaryLabel];

    _progressTrackView = [[UIView alloc] initWithFrame:CGRectZero];
    _progressTrackView.layer.cornerRadius = 3.5;
    _progressTrackView.clipsToBounds = YES;
    [_masteryPanel addSubview:_progressTrackView];

    _progressFillView = [[UIView alloc] initWithFrame:CGRectZero];
    [_progressTrackView addSubview:_progressFillView];

    _continueBtn = [CKBrassButton buttonWithTitle:CKL(@"Continue Learning") style:CKButtonStyleBrass];
    _continueBtn.titleLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:13.0];
    [_continueBtn addTarget:self action:@selector(continueTapped) forControlEvents:UIControlEventTouchUpInside];
    [_masteryPanel addSubview:_continueBtn];

    // Mode Selector
    _modeSegment = [[UISegmentedControl alloc] initWithItems:@[CKL(@"Lessons"), CKL(@"Practice"), CKL(@"Drills"), CKL(@"Openings")]];
    _modeSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    _modeSegment.selectedSegmentIndex = 0;
    [_modeSegment addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:_modeSegment];

    // Main Table
    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.backgroundView = nil;
    _tableView.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    [self.view addSubview:_tableView];

    [self applyTheme];
    [self refreshProgressHeader];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshProgressHeader];
    [_tableView reloadData];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    self.view.backgroundColor = [UIColor clearColor];
    _tableView.backgroundColor = [UIColor clearColor];
    _tableView.separatorColor = [tm separatorColor];

    _academyTitleLabel.textColor = [tm primaryTextColor];
    _academyTitleLabel.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    _academyTitleLabel.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);
    _progressSummaryLabel.textColor = [tm secondaryTextColor];
    _progressTrackView.backgroundColor = light ? [UIColor colorWithWhite:0.0 alpha:0.10] : [UIColor colorWithWhite:0.0 alpha:0.32];
    _progressFillView.backgroundColor = [tm accentColor];
    _modeSegment.tintColor = [tm accentDarkColor];
    [_tableView reloadData];
}

- (void)refreshProgressHeader {
    NSInteger done = [CKLearnCatalog completedLessonCount];
    NSInteger total = (NSInteger)[CKLearnCatalog allLessons].count;
    NSInteger stars = [CKLearnCatalog totalStarsEarned];
    NSInteger maxStars = [CKLearnCatalog totalStarsAvailable];
    NSInteger pDone = [CKLearnCatalog totalPracticeChaptersCompleted];
    NSInteger pTotal = [CKLearnCatalog totalPracticeChaptersCount];

    _progressSummaryLabel.text = [NSString stringWithFormat:CKL(@"Lessons %ld/%ld (★%ld)  •  Practice %ld/%ld"),
                                  (long)done, (long)total, (long)stars, (long)pDone, (long)pTotal];

    CKLearnLesson *nextL = [CKLearnCatalog nextRecommendedLesson];
    if (nextL) {
        NSString *prefix = (done == 0) ? CKL(@"Start: ") : CKL(@"Next: ");
        [_continueBtn setTitle:[prefix stringByAppendingString:nextL.title] forState:UIControlStateNormal];
    } else {
        [_continueBtn setTitle:CKL(@"Practice Again") forState:UIControlStateNormal];
    }

    CGFloat frac = (maxStars > 0) ? ((CGFloat)stars / (CGFloat)maxStars) : 0.0;
    CGRect tr = _progressTrackView.bounds;
    _progressFillView.frame = CGRectMake(0, 0, tr.size.width * MAX(0.0, MIN(1.0, frac)), tr.size.height);
}

#pragma mark - Actions

- (void)continueTapped {
    CKLearnLesson *nextL = [CKLearnCatalog nextRecommendedLesson];
    if (!nextL) return;
    CKLearnLessonVC *vc = [[CKLearnLessonVC alloc] initWithLesson:nextL];
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)modeChanged {
    [_tableView reloadData];
    [_tableView setContentOffset:CGPointZero animated:NO];
}

#pragma mark - TableView DataSource & Delegate

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (_modeSegment.selectedSegmentIndex == 0) {
        return (NSInteger)_chapters.count;
    } else if (_modeSegment.selectedSegmentIndex == 1) {
        return (NSInteger)_practiceChapters.count;
    }
    return 2; // Drills: (Vision | Endgames), Openings: (Analysis Studio | Opening Guides)
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 32.0;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    BOOL light = [tm isLightSkin];
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 32.0)];
    v.backgroundColor = [UIColor clearColor];

    CGFloat leftInset = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? 52.0 : 20.0;
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(leftInset, 6, MAX(0, tableView.bounds.size.width - leftInset - 16), 22)];
    lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    lbl.backgroundColor = [UIColor clearColor];
    lbl.font = [UIFont fontWithName:@"Georgia-Bold" size:14.0];
    lbl.textColor = [tm sectionHeaderTextColor];
    lbl.shadowColor = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.65];
    lbl.shadowOffset = CGSizeMake(0, light ? 1.0 : -1.0);

    if (_modeSegment.selectedSegmentIndex == 0) {
        lbl.text = CKL(_chapters[section]);
    } else if (_modeSegment.selectedSegmentIndex == 1) {
        lbl.text = CKL(_practiceChapters[section]);
    } else if (_modeSegment.selectedSegmentIndex == 2) {
        lbl.text = (section == 0) ? CKL(@"Board Vision") : CKL(@"Endgame & Attack Drills vs. Stockfish 11");
    } else {
        lbl.text = (section == 0) ? CKL(@"Study Tools") : CKL(@"Interactive Opening Guides");
    }
    [v addSubview:lbl];
    return v;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (_modeSegment.selectedSegmentIndex == 0) {
        return (NSInteger)[CKLearnCatalog lessonsForChapter:_chapters[section]].count;
    } else if (_modeSegment.selectedSegmentIndex == 1) {
        return (NSInteger)[CKLearnCatalog practiceStudiesForSection:_practiceChapters[section]].count;
    } else if (_modeSegment.selectedSegmentIndex == 2) {
        return (section == 0) ? 1 : (NSInteger)_drills.count;
    } else {
        return (section == 0) ? 1 : (NSInteger)_openings.count;
    }
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 56.0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *reuseId = @"LearnCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseId];
    CKThemeManager *tm = [CKThemeManager sharedManager];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseId];
        cell.textLabel.font = [UIFont fontWithName:@"HelveticaNeue-Bold" size:15.0];
        cell.detailTextLabel.font = [UIFont fontWithName:@"HelveticaNeue" size:12.0];
        cell.selectedBackgroundView = [[UIView alloc] initWithFrame:CGRectZero];

        UILabel *acc = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 74, 24)];
        acc.backgroundColor = [UIColor clearColor];
        acc.textAlignment = NSTextAlignmentRight;
        acc.font = [UIFont fontWithName:@"Menlo-Bold" size:13.0] ?: [UIFont boldSystemFontOfSize:13.0];
        cell.accessoryView = acc;
    }

    cell.backgroundColor = [tm cardColor];
    cell.textLabel.textColor = [tm primaryTextColor];
    cell.detailTextLabel.textColor = [tm secondaryTextColor];
    cell.selectedBackgroundView.backgroundColor = [tm selectedCellBackgroundColor];

    UILabel *acc = (UILabel *)cell.accessoryView;
    acc.textColor = [tm accentColor];

    if (_modeSegment.selectedSegmentIndex == 0) {
        NSArray *list = [CKLearnCatalog lessonsForChapter:_chapters[indexPath.section]];
        CKLearnLesson *lesson = list[indexPath.row];
        NSInteger stars = [CKLearnCatalog starsForLessonId:lesson.lessonId];
        cell.textLabel.text = lesson.title;
        cell.detailTextLabel.text = [NSString stringWithFormat:CKL(@"%@  •  %ld stages  •  %@"),
                                     CKL(lesson.difficulty), (long)lesson.stages.count, lesson.subtitle];
        if (stars > 0) {
            NSMutableString *stStr = [NSMutableString string];
            for (NSInteger i = 0; i < 3; ++i) [stStr appendString:(i < stars) ? @"★" : @"☆"];
            acc.text = stStr;
            acc.textColor = [tm accentColor];
        } else {
            acc.text = @"☆☆☆ ›";
            acc.textColor = [tm secondaryTextColor];
        }
    } else if (_modeSegment.selectedSegmentIndex == 1) {
        NSArray *studies = [CKLearnCatalog practiceStudiesForSection:_practiceChapters[indexPath.section]];
        CKPracticeStudy *st = studies[indexPath.row];
        NSInteger done = [CKLearnCatalog completedCountForPracticeStudy:st];
        NSInteger tot = (NSInteger)st.chapters.count;
        cell.textLabel.text = st.title;
        cell.detailTextLabel.text = st.subtitle;
        acc.text = [NSString stringWithFormat:@"%ld / %ld ›", (long)done, (long)tot];
        acc.textColor = (done >= tot && tot > 0) ? [tm accentColor] : [tm secondaryTextColor];
    } else if (_modeSegment.selectedSegmentIndex == 2) {
        if (indexPath.section == 0) {
            cell.textLabel.text = CKL(@"Coordinate Vision Trainer");
            cell.detailTextLabel.text = CKL(@"30-second board speed drill to master algebraic coordinates");
            NSInteger best = [CKLearnCatalog bestCoordinateScore];
            acc.text = (best > 0) ? [NSString stringWithFormat:CKL(@"Best %ld ›"), (long)best] : CKL(@"Play ›");
        } else {
            CKLearnDrill *d = _drills[indexPath.row];
            cell.textLabel.text = d.title;
            cell.detailTextLabel.text = d.subtitle;
            acc.text = CKL(@"Spar ›");
        }
    } else {
        if (indexPath.section == 0) {
            cell.textLabel.text = CKL(@"Analysis Board & Stockfish Studio");
            cell.detailTextLabel.text = CKL(@"Evaluate positions, explore master games, tablebase & local engine");
            acc.text = CKL(@"Open ›");
        } else {
            CKLearnOpening *op = _openings[indexPath.row];
            cell.textLabel.text = op.name;
            cell.detailTextLabel.text = op.subtitle;
            acc.text = [NSString stringWithFormat:@"%@ ›", op.eco];
        }
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (_modeSegment.selectedSegmentIndex == 0) {
        NSArray *list = [CKLearnCatalog lessonsForChapter:_chapters[indexPath.section]];
        CKLearnLesson *lesson = list[indexPath.row];
        CKLearnLessonVC *vc = [[CKLearnLessonVC alloc] initWithLesson:lesson];
        [self.navigationController pushViewController:vc animated:YES];
    } else if (_modeSegment.selectedSegmentIndex == 1) {
        NSArray *studies = [CKLearnCatalog practiceStudiesForSection:_practiceChapters[indexPath.section]];
        CKPracticeStudy *st = studies[indexPath.row];
        NSInteger startIdx = [CKLearnCatalog firstIncompleteIndexForPracticeStudy:st];
        CKPracticeVC *vc = [[CKPracticeVC alloc] initWithStudy:st startIndex:startIdx];
        [self.navigationController pushViewController:vc animated:YES];
    } else if (_modeSegment.selectedSegmentIndex == 2) {
        if (indexPath.section == 0) {
            CKLearnCoordinateVC *vc = [[CKLearnCoordinateVC alloc] init];
            [self.navigationController pushViewController:vc animated:YES];
        } else {
            CKLearnDrill *d = _drills[indexPath.row];
            CKGameVC *game = [CKGameVC stockfishGameWithColor:d.playerColor elo:d.stockfishElo time:0.0 increment:0.0];
            game.initialFEN = d.fen;
            game.title = d.title;
            [[CKRootContainerVC sharedRoot] presentGameViewController:game];
        }
    } else {
        if (indexPath.section == 0) {
            [[CKRootContainerVC sharedRoot] presentAnalysisWithPGN:nil];
        } else {
            CKLearnOpening *op = _openings[indexPath.row];
            CKLearnLessonVC *vc = [[CKLearnLessonVC alloc] initWithOpening:op];
            [self.navigationController pushViewController:vc animated:YES];
        }
    }
}

#pragma mark - Layout

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize sz = self.view.bounds.size;
    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
    CGFloat pad = isPad ? 16.0 : 12.0;
    CGFloat contentW = sz.width - pad * 2;

    BOOL wide = (sz.width >= 540.0);
    CGFloat panelH = wide ? 78.0 : 112.0;
    _masteryPanel.frame = CGRectMake(pad, pad, contentW, panelH);

    if (wide) {
        CGFloat btnW = MIN(250.0, floor(contentW * 0.36));
        CGFloat leftW = contentW - btnW - 36.0;
        _academyTitleLabel.frame = CGRectMake(14, 10, leftW, 22);
        _progressSummaryLabel.frame = CGRectMake(14, 34, leftW, 16);
        _progressTrackView.frame = CGRectMake(14, 56, leftW, 7);
        _continueBtn.frame = CGRectMake(contentW - btnW - 14, (panelH - 40) * 0.5, btnW, 40);
    } else {
        _academyTitleLabel.frame = CGRectMake(14, 10, contentW - 28, 22);
        _progressSummaryLabel.frame = CGRectMake(14, 32, contentW - 28, 16);
        _progressTrackView.frame = CGRectMake(14, 53, contentW - 28, 7);
        _continueBtn.frame = CGRectMake(14, 66, contentW - 28, 36);
    }

    CGFloat segY = pad + panelH + 10.0;
    _modeSegment.frame = CGRectMake(pad, segY, contentW, 30.0);

    CGFloat tableY = segY + 36.0;
    _tableView.frame = CGRectMake(0, tableY, sz.width, sz.height - tableY);

    [self refreshProgressHeader];
}

@end
