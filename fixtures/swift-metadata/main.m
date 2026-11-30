#import <UIKit/UIKit.h>
#import "AppDelegate.h"
#import "MetadataDump.h"
#include <stdio.h>

extern int32_t swift_metadata_anchor(void);

int main(int argc, char * argv[]) {
    @autoreleasepool {
#if TARGET_OS_SIMULATOR
        // The XCUITest launches a separate app process; its stdout is not part
        // of the test runner's console log. Mirror the protocol into the app
        // container so the workflow can export it as app-console.log.
        NSString *log = [NSTemporaryDirectory() stringByAppendingPathComponent:@"ipa-hle-console.log"];
        freopen(log.fileSystemRepresentation, "w", stdout);
        setvbuf(stdout, NULL, _IONBF, 0);
#endif
        // The dump runs before UIApplicationMain so the strict HLE reaches it
        // even when the later UIKit/Swift path stops at an unimplemented import.
        md_dump();
        // Keep the Swift object file linked; the return value is not used.
        (void)swift_metadata_anchor();
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
