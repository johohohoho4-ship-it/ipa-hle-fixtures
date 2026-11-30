#import "ViewController.h"
#import "sync_stress.h"
#import <pthread.h>
#import <unistd.h>

static ViewController *gRunner;

typedef struct {
    __unsafe_unretained NSCondition *condition;
    dispatch_semaphore_t ready;
    dispatch_semaphore_t returned;
    int permits;
    int woken;
    BOOL stop;
    BOOL timedSuccess;
} ConditionProbe;

typedef struct {
    ConditionProbe *probe;
    BOOL timed;
} ConditionWorker;

static void *wait_for_condition(void *context) {
    ConditionWorker *worker = context;
    ConditionProbe *probe = worker->probe;
    NSCondition *condition = probe->condition;
    @autoreleasepool {
        [condition lock];
        dispatch_semaphore_signal(probe->ready);
        NSDate *deadline = worker->timed ? [NSDate dateWithTimeIntervalSinceNow:10.0] : nil;
        while (!probe->stop && probe->permits == 0) {
            if (worker->timed) {
                if (![condition waitUntilDate:deadline]) {
                    [condition unlock];
                    return NULL;
                }
                probe->timedSuccess = YES;
            } else {
                [condition wait];
            }
        }
        if (!probe->stop) {
            --probe->permits;
            ++probe->woken;
            dispatch_semaphore_signal(probe->returned);
        }
        [condition unlock];
    }
    return NULL;
}

static BOOL condition_semaphore_wait(dispatch_semaphore_t semaphore) {
    return dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC)) == 0;
}

static int run_condition_probe(void) {
    NSCondition *condition = [[NSCondition alloc] init];
    dispatch_semaphore_t ready = dispatch_semaphore_create(0);
    dispatch_semaphore_t returned = dispatch_semaphore_create(0);
    ConditionProbe probe = { .condition = condition, .ready = ready, .returned = returned };
    pthread_t threads[3];
    ConditionWorker workers[3] = {{&probe, NO}, {&probe, NO}, {&probe, YES}};
    int count = 0;
    while (count < 3 && pthread_create(&threads[count], NULL, wait_for_condition, &workers[count]) == 0) {
        ++count;
    }
    BOOL readyToSignal = count == 3 && condition_semaphore_wait(ready) &&
        condition_semaphore_wait(ready) && condition_semaphore_wait(ready);
    if (readyToSignal) {
        [condition lock];
        probe.permits = 1;
        [condition signal];
        [condition unlock];
    }
    BOOL signaled = readyToSignal && condition_semaphore_wait(returned);

    [condition lock];
    int afterSignal = probe.woken;
    probe.stop = !signaled;
    probe.permits = 2;
    [condition broadcast];
    [condition unlock];

    for (int index = 0; index < count; ++index) {
        pthread_join(threads[index], NULL);
    }

    [condition lock];
    BOOL past = [condition waitUntilDate:[NSDate dateWithTimeIntervalSinceNow:-1.0]];
    BOOL future = [condition waitUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    [condition unlock];

#if !__has_feature(objc_arc)
    [condition release];
    dispatch_release(ready);
    dispatch_release(returned);
#endif
    return signaled && afterSignal == 1 && probe.woken == 3 && probe.timedSuccess && !past && !future ? 0 : 31;
}

static void *run_stress(void *unused) {
    (void)unused;
    int code = sync_stress_run();
    if (code == 0) {
        code = run_condition_probe();
        if (code == 0) {
            static const char line[] = "NSCOND_OK:1:3:1:0:0\n";
            (void)write(STDOUT_FILENO, line, sizeof(line) - 1);
        }
    }
    // The stress blocks while its workers run; report from the main queue so the
    // UI (and an HLE session) stays responsive.
    dispatch_async(dispatch_get_main_queue(), ^{
        [gRunner showResult:code];
    });
    return 0;
}

@interface ViewController ()
@property (nonatomic, strong) UILabel *resultLabel;
- (void)showResult:(int)code;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    gRunner = self;
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentFill;
    content.spacing = 20;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:content];

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:24],
        [content.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-24],
        [content.topAnchor constraintEqualToAnchor:safeArea.topAnchor constant:32],
        [content.bottomAnchor constraintLessThanOrEqualToAnchor:safeArea.bottomAnchor constant:-24]
    ]];

    UILabel *title = [[UILabel alloc] init];
    title.accessibilityIdentifier = @"sync.title";
    title.text = @"Synchronisations-Stress (C2)";
    title.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    title.textColor = UIColor.labelColor;
    title.numberOfLines = 0;
    [content addArrangedSubview:title];

    UILabel *description = [[UILabel alloc] init];
    description.text = @"Vier Worker (Mutex, unfair lock, Atomics), Ringpuffer mit zwei Condition Variables und ein ablaufender Semaphore-Timeout.";
    description.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    description.textColor = UIColor.secondaryLabelColor;
    description.numberOfLines = 0;
    [content addArrangedSubview:description];

    UIButton *runButton = [UIButton buttonWithType:UIButtonTypeSystem];
    runButton.accessibilityIdentifier = @"sync.run";
    UIButtonConfiguration *configuration = [UIButtonConfiguration filledButtonConfiguration];
    configuration.title = @"Stress starten";
    runButton.configuration = configuration;
    [runButton.heightAnchor constraintGreaterThanOrEqualToConstant:52].active = YES;
    [runButton addTarget:self action:@selector(runFixture) forControlEvents:UIControlEventTouchUpInside];
    [content addArrangedSubview:runButton];

    self.resultLabel = [[UILabel alloc] init];
    self.resultLabel.accessibilityIdentifier = @"sync.result";
    self.resultLabel.text = @"Noch nicht gestartet.";
    self.resultLabel.font = [UIFont monospacedSystemFontOfSize:17 weight:UIFontWeightSemibold];
    self.resultLabel.textColor = UIColor.labelColor;
    self.resultLabel.numberOfLines = 0;
    [content addArrangedSubview:self.resultLabel];
}

- (void)runFixture {
    self.resultLabel.text = @"Läuft …";
    pthread_t thread;
    if (pthread_create(&thread, NULL, run_stress, NULL) == 0) {
        pthread_detach(thread);
    } else {
        self.resultLabel.text = @"SYNC_FAIL:exit-30";
    }
}

- (void)showResult:(int)code {
    self.resultLabel.text = code == 0
        ? @"SYNC_OK:8000:125250 NSCOND_OK:1:3:1:0:0"
        : [NSString stringWithFormat:@"SYNC_FAIL:exit-%d", code];
}

@end
