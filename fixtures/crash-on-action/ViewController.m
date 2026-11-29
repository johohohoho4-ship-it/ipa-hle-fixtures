#import "ViewController.h"

#include <dispatch/dispatch.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

// J7 fixture: the app is fully up, then a user action provokes a real crash.
// The crash is delayed by one second so the tap returns before the process dies:
// XCUITest can observe the terminated app instead of failing mid-gesture.
// Paths:
//   Ready    -> "Absturz ausloesen" -> CRASHING -> SIGSEGV (null write)
//   Ready    -> "Nur Ausgabe"       -> STILL_ALIVE (a later command must never run)

static UILabel *sStatus;

static void write_line(const char *line) {
    (void)write(STDOUT_FILENO, line, strlen(line));
    (void)write(STDOUT_FILENO, "\n", 1);
}

__attribute__((noinline)) static void crash_now(void) {
    write_line("CRASH_FIXTURE_SEGV");
    // A real, deterministic access to the unmapped null page.  A plain C null
    // store is undefined behaviour and Clang may delete it in the Release
    // build (the first cloud run stayed alive); the store in assembly is not
    // removable and faults both natively and in IPA-HLE.
#if defined(__aarch64__)
    __asm__ volatile("mov x9, #0\n\tstr wzr, [x9]" ::: "x9");
#else
    volatile int *target = (volatile int *)(uintptr_t)0;
    *target = 1;
#endif
}

@interface ViewController ()
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    sStatus = [[UILabel alloc] initWithFrame:CGRectMake(24, 120, 320, 44)];
    sStatus.accessibilityIdentifier = @"crash.status";
    sStatus.text = @"READY";
    sStatus.font = [UIFont systemFontOfSize:24];
    [self.view addSubview:sStatus];

    UIButton *crash = [UIButton buttonWithType:UIButtonTypeSystem];
    crash.frame = CGRectMake(24, 200, 320, 52);
    crash.accessibilityIdentifier = @"crash.trigger";
    [crash setTitle:@"Absturz ausloesen" forState:UIControlStateNormal];
    [crash addTarget:self action:@selector(crashTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:crash];

    UIButton *harmless = [UIButton buttonWithType:UIButtonTypeSystem];
    harmless.frame = CGRectMake(24, 270, 320, 52);
    harmless.accessibilityIdentifier = @"crash.later";
    [harmless setTitle:@"Nur Ausgabe" forState:UIControlStateNormal];
    [harmless addTarget:self action:@selector(laterTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:harmless];

    write_line("CRASH_FIXTURE_READY");
}

- (void)crashTapped {
    write_line("CRASH_FIXTURE_ARMED");
    sStatus.text = @"CRASHING";
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        crash_now();
    });
}

- (void)laterTapped {
    sStatus.text = @"STILL_ALIVE";
    write_line("CRASH_FIXTURE_STILL_ALIVE");
}

@end
