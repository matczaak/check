#import "CKRootContainerVC.h"
#import "CKThemeManager.h"
#import "CKChromeControls.h"
#import "CKGameVC.h"
#import "CKAnalysisVC.h"

@implementation CKWeakTimerTarget

- (void)fire:(NSTimer *)timer {
    id strongTarget = self.target;
    if (strongTarget && [strongTarget respondsToSelector:self.selector]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        [strongTarget performSelector:self.selector withObject:timer];
#pragma clang diagnostic pop
    } else {
        [timer invalidate];
    }
}

+ (NSTimer *)scheduledTimerWithTimeInterval:(NSTimeInterval)interval target:(id)target selector:(SEL)selector repeats:(BOOL)repeats {
    CKWeakTimerTarget *proxy = [[CKWeakTimerTarget alloc] init];
    proxy.target = target;
    proxy.selector = selector;
    return [NSTimer scheduledTimerWithTimeInterval:interval target:proxy selector:@selector(fire:) userInfo:nil repeats:repeats];
}

+ (NSTimer *)timerWithTimeInterval:(NSTimeInterval)interval target:(id)target selector:(SEL)selector repeats:(BOOL)repeats {
    CKWeakTimerTarget *proxy = [[CKWeakTimerTarget alloc] init];
    proxy.target = target;
    proxy.selector = selector;
    return [NSTimer timerWithTimeInterval:interval target:proxy selector:@selector(fire:) userInfo:nil repeats:repeats];
}

@end

static CKRootContainerVC *gSharedRoot = nil;

@interface CKRootContainerVC ()
@property (nonatomic, strong) NSMutableDictionary *tabVCs;
@property (nonatomic, strong) NSMutableArray *navControllers;
@property (nonatomic, strong) UIViewController *atelierVC;
@property (nonatomic, strong) CKAnalysisVC *analysisVC;
@property (nonatomic, strong, readwrite) UIViewController *activeGameVC;
@property (nonatomic, assign) NSInteger appliedSkin;
@end

@implementation CKRootContainerVC

+ (instancetype)sharedRoot {
    return gSharedRoot;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        gSharedRoot = self;
        _tabVCs = [NSMutableDictionary dictionary];
        _navControllers = [NSMutableArray array];
        _selectedTab = CKAppTabPlay;
        _appliedSkin = -1;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    [[CKThemeManager sharedManager] applyGlobalAppearance];
    [self rebuildTabs];
    [self applyTheme];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyTheme)
                                                 name:CKThemeDidChangeNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
        return UIInterfaceOrientationMaskAll;
    }
    return UIInterfaceOrientationMaskAllButUpsideDown;
}

- (void)setViewController:(UIViewController *)vc forTab:(CKAppTab)tab {
    if (!vc) return;
    if (tab == CKAppTabAtelier) {
        _atelierVC = vc;
        return;
    }
    _tabVCs[@(tab)] = vc;
    if (self.isViewLoaded) {
        [self rebuildTabs];
    }
}

- (void)rebuildTabs {
    NSArray *titles = @[CKL(@"Play"), CKL(@"Puzzles"), CKL(@"Learn"), CKL(@"Watch"), CKL(@"Club")];
    NSArray *icons  = @[@"play", @"puzzles", @"learn", @"watch", @"club"];
    CKThemeManager *tm = [CKThemeManager sharedManager];

    [_navControllers removeAllObjects];
    for (NSInteger i = 0; i < 5; ++i) {
        UIViewController *root = _tabVCs[@(i)];
        if (!root) continue;

        if (!root.title.length) {
            root.title = titles[i];
        }
        if (i == CKAppTabPlay || i == CKAppTabClub) {
            UIImage *gear = [tm uiIconNamed:@"atelier"];
            UIBarButtonItem *gearItem = gear
                ? [[UIBarButtonItem alloc] initWithImage:gear style:UIBarButtonItemStylePlain target:self action:@selector(showAtelier)]
                : [[UIBarButtonItem alloc] initWithTitle:CKL(@"Settings") style:UIBarButtonItemStylePlain target:self action:@selector(showAtelier)];
            root.navigationItem.rightBarButtonItem = gearItem;
        }

        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:root];
        nav.tabBarItem = [[UITabBarItem alloc] initWithTitle:titles[i]
                                                       image:[tm uiIconNamed:icons[i]]
                                                         tag:i];
        [_navControllers addObject:nav];
    }

    if (_navControllers.count > 0) {
        self.viewControllers = _navControllers;
        NSUInteger idx = (_selectedTab >= 0) ? MIN((NSUInteger)_selectedTab, _navControllers.count - 1) : 0;
        self.selectedIndex = idx;
    }
}

- (void)selectTab:(CKAppTab)tab {
    if (tab == CKAppTabAtelier) {
        [self showAtelier];
        return;
    }
    _selectedTab = tab;
    if (tab < (CKAppTab)self.viewControllers.count) {
        self.selectedIndex = (NSUInteger)tab;
    }
}

- (UINavigationController *)currentNavController {
    if ([self.selectedViewController isKindOfClass:[UINavigationController class]]) {
        return (UINavigationController *)self.selectedViewController;
    }
    return _navControllers.count > 0 ? _navControllers[0] : nil;
}

- (void)showAtelier {
    if (!_atelierVC) return;
    UINavigationController *ownerNav = _atelierVC.navigationController;
    if (ownerNav && [_navControllers containsObject:ownerNav]) {
        self.selectedViewController = ownerNav;
        [ownerNav popToViewController:_atelierVC animated:YES];
        return;
    }
    UINavigationController *nav = [self currentNavController];
    if (!nav) return;
    [nav pushViewController:_atelierVC animated:YES];
}

- (void)presentAnalysisWithPGN:(NSString *)pgn {
    if (!_analysisVC) {
        _analysisVC = [[CKAnalysisVC alloc] init];
    }
    UINavigationController *ownerNav = _analysisVC.navigationController;
    if (ownerNav && [_navControllers containsObject:ownerNav]) {
        self.selectedViewController = ownerNav;
        [ownerNav popToViewController:_analysisVC animated:YES];
    } else {
        UINavigationController *nav = [self currentNavController];
        if (nav) {
            [nav pushViewController:_analysisVC animated:YES];
        }
    }
    if (pgn.length > 0) {
        [_analysisVC loadPGN:pgn];
    }
}

- (void)presentGameViewController:(UIViewController *)gameVC {
    if (!gameVC) return;
    _activeGameVC = gameVC;
    if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPhone) {
        gameVC.hidesBottomBarWhenPushed = YES;
    }
    UINavigationController *ownerNav = gameVC.navigationController;
    if (ownerNav && [_navControllers containsObject:ownerNav]) {
        self.selectedViewController = ownerNav;
        [ownerNav popToViewController:gameVC animated:YES];
        [self updateActiveGamePills];
        return;
    }
    UINavigationController *nav = [self currentNavController];
    if (!nav) return;
    [nav pushViewController:gameVC animated:YES];
    [self updateActiveGamePills];
}

- (void)dismissGameViewController {
    UIViewController *vc = _activeGameVC;
    _activeGameVC = nil;
    if (vc) {
        UINavigationController *ownerNav = vc.navigationController;
        if (ownerNav && [ownerNav.viewControllers containsObject:vc] && !vc.isMovingFromParentViewController) {
            NSUInteger idx = [ownerNav.viewControllers indexOfObject:vc];
            if (idx > 0) {
                [ownerNav popToViewController:ownerNav.viewControllers[idx - 1] animated:YES];
            }
        }
    }
    [self updateActiveGamePills];
}

- (BOOL)isPresentingGameWithId:(NSString *)gameId {
    if (gameId.length == 0 || !_activeGameVC) return NO;
    if ([_activeGameVC isKindOfClass:[CKGameVC class]]) {
        return [((CKGameVC *)_activeGameVC).onlineGameId isEqualToString:gameId];
    }
    return NO;
}

- (void)dismissGameWithId:(NSString *)gameId {
    if ([self isPresentingGameWithId:gameId]) {
        [self dismissGameViewController];
    }
}

- (void)activeGamePillTapped {
    if (_activeGameVC) {
        [self presentGameViewController:_activeGameVC];
    }
}

- (void)updateActiveGamePills {
    for (UINavigationController *nav in _navControllers) {
        UIViewController *root = nav.viewControllers.count > 0 ? nav.viewControllers[0] : nil;
        if (!root) continue;
        UIBarButtonItem *existing = root.navigationItem.leftBarButtonItem;
        if (_activeGameVC) {
            if (!existing || existing.target == self) {
                UIBarButtonItem *liveBtn = [[UIBarButtonItem alloc] initWithTitle:CKL(@"Live Game")
                                                                            style:UIBarButtonItemStyleDone
                                                                           target:self
                                                                           action:@selector(activeGamePillTapped)];
                root.navigationItem.leftBarButtonItem = liveBtn;
            }
        } else if (existing.target == self) {
            root.navigationItem.leftBarButtonItem = nil;
        }
    }
}

- (void)applyTheme {
    CKThemeManager *tm = [CKThemeManager sharedManager];
    if (_appliedSkin == (NSInteger)tm.skin) return;
    _appliedSkin = (NSInteger)tm.skin;
    [tm applyGlobalAppearance];

    UIColor *bgCol = [tm backgroundColor];
    self.view.backgroundColor = bgCol;

    UIImage *tabBg = [tm tabBarBackgroundImage];
    if (tabBg) {
        [self.tabBar setBackgroundImage:tabBg];
    }
    [self.tabBar setSelectedImageTintColor:[tm accentColor]];

    UIImage *navBg = [tm navBarBackgroundImage];
    BOOL light = [tm isLightSkin];
    UIColor *tabNormalCol = light
        ? [UIColor colorWithRed:0x4A/255.0 green:0x3C/255.0 blue:0x30/255.0 alpha:1.0]
        : [tm secondaryTextColor];
    NSDictionary *tabNormalAttrs = @{
        UITextAttributeTextColor: tabNormalCol,
        UITextAttributeTextShadowColor: [UIColor clearColor],
        UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetZero],
        UITextAttributeFont: [UIFont fontWithName:@"HelveticaNeue-Bold" size:10.0]
    };
    NSDictionary *tabSelectedAttrs = @{
        UITextAttributeTextColor: [tm accentColor],
        UITextAttributeTextShadowColor: [UIColor clearColor],
        UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetZero],
        UITextAttributeFont: [UIFont fontWithName:@"HelveticaNeue-Bold" size:10.0]
    };

    UIColor *titleCol = light
        ? [UIColor colorWithRed:0x2B/255.0 green:0x20/255.0 blue:0x16/255.0 alpha:1.0]
        : [UIColor colorWithRed:0xF6/255.0 green:0xED/255.0 blue:0xE0/255.0 alpha:1.0];
    UIColor *shadowCol = light ? [UIColor colorWithWhite:1.0 alpha:0.65] : [UIColor colorWithWhite:0.0 alpha:0.75];
    NSValue *shadowOff = [NSValue valueWithUIOffset:UIOffsetMake(0, light ? 1.0 : -1.0)];
    NSDictionary *titleAttrs = @{
        UITextAttributeFont: [UIFont fontWithName:@"Georgia-Bold" size:19.0],
        UITextAttributeTextColor: titleCol,
        UITextAttributeTextShadowColor: shadowCol,
        UITextAttributeTextShadowOffset: shadowOff
    };

    for (UINavigationController *nav in _navControllers) {
        nav.view.backgroundColor = bgCol;
        [nav.tabBarItem setTitleTextAttributes:tabNormalAttrs forState:UIControlStateNormal];
        [nav.tabBarItem setTitleTextAttributes:tabSelectedAttrs forState:UIControlStateSelected];
        if (navBg) {
            [nav.navigationBar setBackgroundImage:navBg forBarMetrics:UIBarMetricsDefault];
        }
        [nav.navigationBar setTintColor:[tm accentDarkColor]];
        [nav.navigationBar setTitleTextAttributes:titleAttrs];
    }
}

@end
