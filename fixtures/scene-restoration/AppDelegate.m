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
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    printf("F1R_APP phase=%s event=didFinish\n", RestorationPhase());
    return YES;
}
@end

@implementation SceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    NSUserActivity *activity = session.stateRestorationActivity;
    NSNumber *value = activity.userInfo[@"value"];
    NSString *savedSession = activity.userInfo[@"session"];
    printf("F1R_SCENE phase=%s event=willConnect activity=%d value=%ld sameSession=%d\n", RestorationPhase(),
           activity != nil, (long)value.integerValue, [savedSession isEqualToString:session.persistentIdentifier]);
    ViewController *viewController = [ViewController new];
    viewController.value = value.integerValue;
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = viewController;
    [self.window makeKeyAndVisible];
}
- (void)sceneDidBecomeActive:(UIScene *)scene {
    printf("F1R_SCENE phase=%s event=active\n", RestorationPhase());
}
- (void)sceneWillResignActive:(UIScene *)scene {
    printf("F1R_SCENE phase=%s event=resign\n", RestorationPhase());
}
- (void)sceneDidEnterBackground:(UIScene *)scene {
    printf("F1R_SCENE phase=%s event=background\n", RestorationPhase());
    ExitAfterBackgroundSave();
}
- (NSUserActivity *)stateRestorationActivityForScene:(UIScene *)scene {
    ViewController *controller = (ViewController *)self.window.rootViewController;
    NSUserActivity *activity = [[NSUserActivity alloc] initWithActivityType:@"org.ipahle.fixture.scene-restoration"];
    activity.userInfo = @{@"value": @(controller.value), @"session": scene.session.persistentIdentifier};
    printf("F1R_SCENE phase=%s event=saveActivity value=%ld\n", RestorationPhase(), (long)controller.value);
    return activity;
}
- (void)scene:(UIScene *)scene restoreInteractionStateWithUserActivity:(NSUserActivity *)activity {
    NSNumber *value = activity.userInfo[@"value"];
    printf("F1R_SCENE phase=%s event=restoreInteraction value=%ld\n", RestorationPhase(), (long)value.integerValue);
    if (value) ((ViewController *)self.window.rootViewController).value = value.integerValue;
}
@end
