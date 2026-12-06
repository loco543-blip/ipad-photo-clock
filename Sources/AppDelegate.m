#import "AppDelegate.h"
#import "PhotoFrameViewController.h"
#import "SettingsManager.h"

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.backgroundColor = [UIColor blackColor];

    PhotoFrameViewController *rootVC = [[PhotoFrameViewController alloc] init];
    self.window.rootViewController = rootVC;
    [self.window makeKeyAndVisible];

    [self applyIdleTimerSetting];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(applyIdleTimerSetting)
                                                 name:PCFSettingsDidChangeNotification
                                               object:nil];
    return YES;
}

- (void)applyIdleTimerSetting {
    BOOL keepAwake = [SettingsManager sharedManager].keepScreenAwake;
    [UIApplication sharedApplication].idleTimerDisabled = keepAwake;
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    [self applyIdleTimerSetting];
}

- (void)applicationWillResignActive:(UIApplication *)application {
    [UIApplication sharedApplication].idleTimerDisabled = NO;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
