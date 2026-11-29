#import <UIKit/UIKit.h>
#import "AppDelegate.h"
#include <stdio.h>
#include <unistd.h>

int sSavedStderrFd = -1;

int main(int argc, char * argv[]) {
    @autoreleasepool {
#if TARGET_OS_SIMULATOR
        // XCUITest launches a separate app process; its stdout is not included
        // in the test runner's console log. Keep the same protocol in a file.
        // NSLog writes to stderr, so both streams share one open file: after
        // freopen(stdout) the duplicate descriptor keeps one offset and the
        // lines stay in call order.
        NSString *log = [NSTemporaryDirectory() stringByAppendingPathComponent:@"ipa-hle-console.log"];
        freopen(log.fileSystemRepresentation, "w", stdout);
        setvbuf(stdout, NULL, _IONBF, 0);
        sSavedStderrFd = dup(STDERR_FILENO);
        dup2(STDOUT_FILENO, STDERR_FILENO);
#endif
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
