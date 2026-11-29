#import "ViewController.h"

#import <CoreFoundation/CoreFoundation.h>
#import <QuartzCore/QuartzCore.h>
#import <dispatch/dispatch.h>
#import <stdint.h>
#import <stdio.h>
#import <string.h>
#import <unistd.h>

// C4: one run loop, two dispatch clock kinds, one CFRunLoop timer and one
// NSTimer. Both mixed-clock orders are measured in the same run:
//   cycle 1: wall deadline 1.0 s is earlier than the mach deadline 1.5 s
//   cycle 2: mach deadline 2.2 s is earlier than the wall deadline 2.7 s
// A run loop that advances only one of the two clocks loses the earlier
// deadline of the other clock (the C4 batch-clock bug).

enum {
    MARK_NSTIMER = 0x54,   // 'T'
    MARK_CFR = 0x43,       // 'C'
    MARK_WALL_1 = 0x57,    // 'W'
    MARK_MACH_1 = 0x4D,    // 'M'
    MARK_MACH_2 = 0x45,    // 'E'
    MARK_WALL_2 = 0x42,    // 'B'
};

static double sStartMedia;
static CFAbsoluteTime sStartWall;
static int sOrder[16];
static double sWhenMs[16];
static int sOrderCount;
static int sCFRFired;
static int sNTimerTicks;
static int sNTimerInvalidated;
static int sFinished;
static NSTimer *sNSTimer;
static __unsafe_unretained UILabel *sStatusLabel;

static void write_line(const char *line) {
    size_t remaining = strlen(line);
    const char *cursor = line;
    while (remaining > 0) {
        ssize_t written = write(STDOUT_FILENO, cursor, remaining);
        if (written <= 0) {
            break;
        }
        cursor += written;
        remaining -= (size_t)written;
    }
    (void)write(STDOUT_FILENO, "\n", 1);
}

static double elapsed_ms(void) {
    // CACurrentMediaTime is the mach clock in seconds; it avoids the
    // libSystem wrapper mach_timebase_info, whose strict HLE path stops named.
    return (CACurrentMediaTime() - sStartMedia) * 1000.0;
}

static void record_marker(int marker) {
    if (sOrderCount < 16) {
        sOrder[sOrderCount] = marker;
        sWhenMs[sOrderCount] = elapsed_ms();
        sOrderCount += 1;
    }
}

static int index_of(int marker) {
    for (int index = 0; index < sOrderCount; index += 1) {
        if (sOrder[index] == marker) {
            return index;
        }
    }
    return -1;
}

static const char *name_of(int marker) {
    switch (marker) {
        case MARK_NSTIMER: return "nstimer";
        case MARK_CFR: return "cfr";
        case MARK_WALL_1: return "wall";
        case MARK_MACH_1: return "mach";
        case MARK_MACH_2: return "mach";
        case MARK_WALL_2: return "wall";
        default: return "?";
    }
}

static int cycle_ok(int first, int second) {
    int a = index_of(first);
    int b = index_of(second);
    return a >= 0 && b >= 0 && a < b;
}

static void set_status(NSString *text) {
    UILabel *label = sStatusLabel;
    if (label != nil) {
        label.text = text;
    }
}

static void append_text(char *destination, size_t capacity, const char *text) {
    size_t used = strlen(destination);
    while (*text != '\0' && used + 1 < capacity) {
        destination[used] = *text;
        used += 1;
        text += 1;
    }
    destination[used] = '\0';
}

static void build_sequence(char *sequence, size_t capacity) {
    sequence[0] = '\0';
    for (int index = 0; index < sOrderCount; index += 1) {
        if (index > 0) {
            append_text(sequence, capacity, ",");
        }
        append_text(sequence, capacity, name_of(sOrder[index]));
    }
}

static void finish_if_complete(void) {
    if (sFinished) {
        return;
    }
    if (!sCFRFired || sNTimerTicks != 4 || !sNTimerInvalidated) {
        return;
    }
    if (index_of(MARK_WALL_1) < 0 || index_of(MARK_MACH_1) < 0 ||
        index_of(MARK_MACH_2) < 0 || index_of(MARK_WALL_2) < 0) {
        return;
    }
    sFinished = 1;

    int wallFirst = cycle_ok(MARK_WALL_1, MARK_MACH_1);
    int machFirst = cycle_ok(MARK_MACH_2, MARK_WALL_2);
    int runloopOk = sCFRFired == 1 && sNTimerTicks == 4 && sNTimerInvalidated;
    int wallGapMs = (int)(sWhenMs[index_of(MARK_MACH_1)] - sWhenMs[index_of(MARK_WALL_1)] + 0.5);
    int machGapMs = (int)(sWhenMs[index_of(MARK_WALL_2)] - sWhenMs[index_of(MARK_MACH_2)] + 0.5);

    char sequence[256];
    build_sequence(sequence, sizeof(sequence));

    char line[512];
    snprintf(line, sizeof(line), "C4_MIX cycle=wall_then_mach order=%s,%s ok=%d",
             name_of(MARK_WALL_1), name_of(MARK_MACH_1), wallFirst);
    write_line(line);
    snprintf(line, sizeof(line), "C4_MIX cycle=mach_then_wall order=%s,%s ok=%d",
             name_of(MARK_MACH_2), name_of(MARK_WALL_2), machFirst);
    write_line(line);
    snprintf(line, sizeof(line), "C4_RUNLOOP cfr=%d nstimer=%d invalidated=%d ok=%d",
             sCFRFired, sNTimerTicks, sNTimerInvalidated, runloopOk);
    write_line(line);
    snprintf(line, sizeof(line), "C4_SEQUENCE %s", sequence);
    write_line(line);
    snprintf(line, sizeof(line), "C4_GAP wall_then_mach=+%dms mach_then_wall=+%dms", wallGapMs, machGapMs);
    write_line(line);
    write_line(wallFirst && machFirst && runloopOk ? "C4_MIX_OK" : "C4_MIX_FAIL");
    set_status(wallFirst && machFirst && runloopOk ? @"C4_MIX_OK" : @"C4_MIX_FAIL");
}

static void watchdog_fired(void *context) {
    (void)context;
    if (sFinished) {
        return;
    }
    sFinished = 1;
    char sequence[256];
    build_sequence(sequence, sizeof(sequence));
    char line[512];
    snprintf(line, sizeof(line), "C4_WATCHDOG cfr=%d nstimer=%d invalidated=%d sequence=%s",
             sCFRFired, sNTimerTicks, sNTimerInvalidated, sequence);
    write_line(line);
    write_line("C4_MIX_FAIL");
    set_status(@"C4_MIX_FAIL");
}

static void dispatch_fired(void *context) {
    record_marker((int)(intptr_t)context);
    finish_if_complete();
}

@interface ViewController ()
- (void)runMeasurement;
- (void)nstimerTick:(NSTimer *)timer;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentCenter;
    content.spacing = 24;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:content];

    UILabel *title = [[UILabel alloc] init];
    title.accessibilityIdentifier = @"c4.title";
    title.text = @"CFRunLoop / NSTimer Mischuhr";
    title.font = [UIFont systemFontOfSize:24 weight:UIFontWeightBold];
    [content addArrangedSubview:title];

    UILabel *status = [[UILabel alloc] init];
    status.accessibilityIdentifier = @"c4.status";
    status.text = @"C4-Messung läuft …";
    status.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    [content addArrangedSubview:status];
    sStatusLabel = status;

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintGreaterThanOrEqualToAnchor:safeArea.leadingAnchor constant:20],
        [content.trailingAnchor constraintLessThanOrEqualToAnchor:safeArea.trailingAnchor constant:-20],
        [content.centerYAnchor constraintEqualToAnchor:safeArea.centerYAnchor]
    ]];

    // Defer the measurement until the first frame is on screen: the following
    // timers all run on the main run loop, not on a worker queue.
    dispatch_async(dispatch_get_main_queue(), ^{
        [self runMeasurement];
    });
}

- (void)runMeasurement {
    sStartMedia = CACurrentMediaTime();
    sStartWall = CFAbsoluteTimeGetCurrent();

    CFRunLoopTimerRef cfrTimer = CFRunLoopTimerCreateWithHandler(
        kCFAllocatorDefault, sStartWall + 0.8, 0.0, 0, 0, ^(CFRunLoopTimerRef timer) {
            sCFRFired = 1;
            record_marker(MARK_CFR);
            finish_if_complete();
        });
    CFRunLoopAddTimer(CFRunLoopGetMain(), cfrTimer, kCFRunLoopDefaultMode);
    CFRelease(cfrTimer);

    sNSTimer = [NSTimer scheduledTimerWithTimeInterval:0.6
                                                target:self
                                              selector:@selector(nstimerTick:)
                                              userInfo:nil
                                               repeats:YES];

    dispatch_queue_t mainQueue = dispatch_get_main_queue();
    // Cycle 1: the wall deadline is earlier than the mach deadline.
    dispatch_after_f(dispatch_walltime(NULL, 1000ULL * 1000 * 1000), mainQueue,
                     (void *)(intptr_t)MARK_WALL_1, dispatch_fired);
    dispatch_after_f(dispatch_time(DISPATCH_TIME_NOW, 1500ULL * 1000 * 1000), mainQueue,
                     (void *)(intptr_t)MARK_MACH_1, dispatch_fired);
    // Cycle 2: the mach deadline is earlier than the wall deadline.
    dispatch_after_f(dispatch_time(DISPATCH_TIME_NOW, 2200ULL * 1000 * 1000), mainQueue,
                     (void *)(intptr_t)MARK_MACH_2, dispatch_fired);
    dispatch_after_f(dispatch_walltime(NULL, 2700ULL * 1000 * 1000), mainQueue,
                     (void *)(intptr_t)MARK_WALL_2, dispatch_fired);
    // A dropped deadline must print a named failure instead of leaving the app silent.
    dispatch_after_f(dispatch_time(DISPATCH_TIME_NOW, 4000ULL * 1000 * 1000), mainQueue,
                     NULL, watchdog_fired);
}

- (void)nstimerTick:(NSTimer *)timer {
    sNTimerTicks += 1;
    record_marker(MARK_NSTIMER);
    if (sNTimerTicks >= 4) {
        BOOL wasValid = timer.isValid;
        [timer invalidate];
        sNTimerInvalidated = wasValid && !timer.isValid;
    }
    finish_if_complete();
}

@end
