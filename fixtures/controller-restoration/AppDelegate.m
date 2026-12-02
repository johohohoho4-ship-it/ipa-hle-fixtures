#import "AppDelegate.h"
#import "ViewController.h"
#include <stdio.h>
#include <string.h>
#include <unistd.h>

const char *RestorationPhase(void) {
    NSArray<NSString *> *arguments = NSProcessInfo.processInfo.arguments;
    if ([arguments containsObject:@"--restoration-save"]) return "save";
    if ([arguments containsObject:@"--restoration-read"]) return "read";
    return "cold";
}

static void ExitAfterBackgroundSave(void) {
    if (strcmp(RestorationPhase(), "save") != 0) return;
    UIApplication *app = UIApplication.sharedApplication;
    UIBackgroundTaskIdentifier task = [app beginBackgroundTaskWithExpirationHandler:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        printf("F1R_APP phase=save event=backgroundExit\n");
        if (task != UIBackgroundTaskInvalid) [app endBackgroundTask:task];
        _exit(0);
    });
}

@implementation AppDelegate
- (BOOL)application:(UIApplication *)application willFinishLaunchingWithOptions:(NSDictionary *)options {
    printf("F1R_APP phase=%s event=willFinish\n", RestorationPhase());
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    ViewController *controller = [ViewController new];
    controller.restorationIdentifier = @"root";
    controller.restorationClass = [ViewController class];
    self.window.rootViewController = controller;
    return YES;
}
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    printf("F1R_APP phase=%s event=didFinish\n", RestorationPhase());
    [self.window makeKeyAndVisible];
    return YES;
}
- (BOOL)application:(UIApplication *)application shouldSaveSecureApplicationState:(NSCoder *)coder {
    printf("F1R_APP phase=%s event=shouldSave secure=%d\n", RestorationPhase(), coder.requiresSecureCoding);
    return YES;
}
- (BOOL)application:(UIApplication *)application shouldRestoreSecureApplicationState:(NSCoder *)coder {
    printf("F1R_APP phase=%s event=shouldRestore secure=%d\n", RestorationPhase(), coder.requiresSecureCoding);
    return YES;
}
- (void)application:(UIApplication *)application willEncodeRestorableStateWithCoder:(NSCoder *)coder {
    printf("F1R_APP phase=%s event=willEncode\n", RestorationPhase());
}
- (void)application:(UIApplication *)application didDecodeRestorableStateWithCoder:(NSCoder *)coder {
    printf("F1R_APP phase=%s event=didDecode\n", RestorationPhase());
}
- (void)applicationDidEnterBackground:(UIApplication *)application {
    printf("F1R_APP phase=%s event=background\n", RestorationPhase());
    ExitAfterBackgroundSave();
}
@end
