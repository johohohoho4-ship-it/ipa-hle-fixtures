#import "ViewController.h"

#import <dispatch/dispatch.h>
#import <pthread.h>
#import <stdatomic.h>
#import <stdint.h>
#import <stdio.h>
#import <string.h>
#import <unistd.h>

// C1 native acceptance: concurrent guest threads plus guest callbacks.
//
// Four POSIX threads and eight concurrent dispatch blocks run in every wave. Both
// call the same guest C function through a function pointer, keep a per-thread
// pthread-specific value, and report deterministic sums. Three waves exercise
// repeated spawn/join under load. The expected line values are exact; the run must
// finish without a fault, deadlock or watchdog stop.

enum {
    C1_WORKERS = 4,
    C1_WAVES = 3,
    C1_ITERS = 20000,
    C1_BLOCKS = 8,
    C1_BLOCK_ITERS = 5000,
    C1_PROGRESS_STEP = 256,
};

typedef uint64_t (*C1Step)(int worker, int index);

typedef struct {
    int worker;
    int wave;
} C1Job;

static pthread_key_t sKey;
static _Atomic int sProgress[C1_WORKERS];
static _Atomic int sInterleaved;
static _Atomic int sCallbackCalls;
static _Atomic int sTlsOk;
static _Atomic int sBlockRuns;
static _Atomic int sMainQueueWasMain;
static C1Job sJobs[C1_WAVES][C1_WORKERS];
static uint64_t sWorkerSums[C1_WAVES][C1_WORKERS];
static uint64_t sBlockSums[C1_WAVES][C1_BLOCKS];
static pthread_t sThreadIds[C1_WAVES][C1_WORKERS];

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

static uint64_t c1_step(int worker, int index) {
    return (uint64_t)((index * (worker + 1) + worker) & 0xFF);
}

/** Guest-to-guest callback through a function pointer, called under load. */
static uint64_t c1_apply(C1Step step, int worker, int count) {
    uint64_t sum = 0;
    for (int index = 0; index < count; index++) {
        sum += step(worker, index);
    }
    return sum;
}

static void *c1_worker(void *argument) {
    C1Job *job = (C1Job *)argument;
    int worker = job->worker;
    int wave = job->wave;
    void *expected = (void *)(intptr_t)(worker + 1);
    if (pthread_setspecific(sKey, expected) != 0) {
        atomic_store(&sTlsOk, 0);
        return (void *)(intptr_t)0;
    }
    uint64_t sum = 0;
    for (int index = 0; index < C1_ITERS; index++) {
        if ((index % C1_PROGRESS_STEP) == 0) {
            atomic_store(&sProgress[worker], index + 1);
            for (int other = 0; other < C1_WORKERS; other++) {
                if (other != worker && atomic_load(&sProgress[other]) > 0) {
                    atomic_store(&sInterleaved, 1);
                }
            }
            if (pthread_getspecific(sKey) != expected) {
                atomic_store(&sTlsOk, 0);
            }
        }
        atomic_fetch_add(&sCallbackCalls, 1);
        sum += c1_step(worker, index);
    }
    sWorkerSums[wave][worker] = sum;
    return expected;
}

static void c1_block(int wave, int block) {
    uint64_t sum = 0;
    for (int index = 0; index < C1_BLOCK_ITERS; index++) {
        atomic_fetch_add(&sCallbackCalls, 1);
        sum += c1_step(100 + block, index);
    }
    sBlockSums[wave][block] = sum;
    atomic_fetch_add(&sBlockRuns, 1);
}

static BOOL run_wave(int wave) {
    for (int worker = 0; worker < C1_WORKERS; worker++) {
        atomic_store(&sProgress[worker], 0);
    }
    int calls_before = atomic_load(&sCallbackCalls);

    int created = 0;
    for (int worker = 0; worker < C1_WORKERS; worker++) {
        sJobs[wave][worker].worker = worker;
        sJobs[wave][worker].wave = wave;
        if (pthread_create(&sThreadIds[wave][worker], NULL, c1_worker, &sJobs[wave][worker]) != 0) {
            break;
        }
        created++;
    }

    dispatch_group_t group = dispatch_group_create();
    dispatch_queue_t queue = dispatch_queue_create(
        "org.ipahle.fixture.pthreadconcurrency.load", DISPATCH_QUEUE_CONCURRENT
    );
    for (int block = 0; block < C1_BLOCKS; block++) {
        dispatch_group_async(group, queue, ^{
            c1_block(wave, block);
        });
    }

    dispatch_semaphore_t mainSignal = dispatch_semaphore_create(0);
    atomic_store(&sMainQueueWasMain, 0);
    dispatch_async(dispatch_get_main_queue(), ^{
        atomic_store(&sMainQueueWasMain, pthread_main_np() != 0);
        dispatch_semaphore_signal(mainSignal);
    });
    BOOL mainHop = dispatch_semaphore_wait(
        mainSignal, dispatch_time(DISPATCH_TIME_NOW, 20LL * 1000 * 1000 * 1000)
    ) == 0 && atomic_load(&sMainQueueWasMain) == 1;

    BOOL groupDone = dispatch_group_wait(
        group, dispatch_time(DISPATCH_TIME_NOW, 20LL * 1000 * 1000 * 1000)
    ) == 0;

    int joined = 0;
    BOOL resultsMatch = YES;
    for (int worker = 0; worker < created; worker++) {
        void *result = NULL;
        if (pthread_join(sThreadIds[wave][worker], &result) != 0) {
            continue;
        }
        joined++;
        if ((intptr_t)result != worker + 1) {
            resultsMatch = NO;
        }
    }

    BOOL distinct = YES;
    for (int left = 0; left < created; left++) {
        for (int right = left + 1; right < created; right++) {
            if (pthread_equal(sThreadIds[wave][left], sThreadIds[wave][right]) != 0) {
                distinct = NO;
            }
        }
    }

    BOOL tlsIsolated = pthread_getspecific(sKey) == NULL;
    BOOL blockSumsMatch = YES;
    for (int block = 0; block < C1_BLOCKS; block++) {
        if (sBlockSums[wave][block] != c1_apply(c1_step, 100 + block, C1_BLOCK_ITERS)) {
            blockSumsMatch = NO;
        }
    }
    BOOL workerSumsMatch = YES;
    for (int worker = 0; worker < C1_WORKERS; worker++) {
        if (sWorkerSums[wave][worker] != c1_apply(c1_step, worker, C1_ITERS)) {
            workerSumsMatch = NO;
        }
    }

    int calls = atomic_load(&sCallbackCalls) - calls_before;
    BOOL passed = created == C1_WORKERS && distinct && joined == created && resultsMatch
        && atomic_load(&sTlsOk) == 1 && tlsIsolated && groupDone && mainHop
        && blockSumsMatch && workerSumsMatch && calls == C1_WORKERS * C1_ITERS + C1_BLOCKS * C1_BLOCK_ITERS;

    char line[256];
    snprintf(line, sizeof(line),
             "C1_LOAD wave=%d threads=%d distinct=%d joined=%d tls=%d group=%d main=%d calls=%d ok=%d",
             wave, created, distinct, joined, atomic_load(&sTlsOk) && tlsIsolated, groupDone,
             mainHop, calls, passed);
    write_line(line);
    return passed;
}

static BOOL run_concurrency_scenario(void) {
    if (pthread_key_create(&sKey, NULL) != 0) {
        write_line("C1_LOAD key=FAIL");
        write_line("C1_LOAD_FAIL");
        return NO;
    }
    atomic_store(&sTlsOk, 1);
    atomic_store(&sInterleaved, 0);
    atomic_store(&sCallbackCalls, 0);
    atomic_store(&sBlockRuns, 0);

    BOOL passed = YES;
    for (int wave = 0; wave < C1_WAVES; wave++) {
        passed = run_wave(wave) && passed;
    }

    int blocks = atomic_load(&sBlockRuns);
    int calls = atomic_load(&sCallbackCalls);
    int interleaved = atomic_load(&sInterleaved);
    BOOL loadPassed = passed && interleaved == 1 && blocks == C1_WAVES * C1_BLOCKS
        && calls == C1_WAVES * (C1_WORKERS * C1_ITERS + C1_BLOCKS * C1_BLOCK_ITERS);
    char line[256];
    snprintf(line, sizeof(line), "C1_LOAD stress interleaved=%d blocks=%d calls=%d ok=%d",
             interleaved, blocks, calls, loadPassed);
    write_line(line);
    (void)pthread_key_delete(sKey);
    write_line(loadPassed ? "C1_LOAD_OK" : "C1_LOAD_FAIL");
    return loadPassed;
}

@interface ViewController ()
@property (nonatomic, strong) UILabel *statusLabel;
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
    title.accessibilityIdentifier = @"pthreadconcurrency.title";
    title.text = @"pthread concurrency fixture";
    title.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    [content addArrangedSubview:title];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.accessibilityIdentifier = @"pthreadconcurrency.status";
    self.statusLabel.text = @"C1-Last läuft …";
    self.statusLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    [content addArrangedSubview:self.statusLabel];

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintGreaterThanOrEqualToAnchor:safeArea.leadingAnchor constant:20],
        [content.trailingAnchor constraintLessThanOrEqualToAnchor:safeArea.trailingAnchor constant:-20],
        [content.centerYAnchor constraintEqualToAnchor:safeArea.centerYAnchor]
    ]];

    // Run off the main thread so the main-queue callback can be observed while
    // the worker threads and dispatch blocks are in flight.
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        BOOL passed = run_concurrency_scenario();
        dispatch_async(dispatch_get_main_queue(), ^{
            self.statusLabel.text = passed ? @"PTHREAD_CONCURRENCY_OK" : @"PTHREAD_CONCURRENCY_FAIL";
        });
    });
}

@end
