#import "ViewController.h"
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum Mode { Returned, Exited, Cancelled, Detached };
static int tlvLog[8], tlvCount, keyLog[8], keyCount, deletedCalls;
static int order[8], orderCount;
static bool sameThread, clearedBeforeKeyCall, cancelSetupOK, detachedDone;
static Mode currentMode;
static pthread_mutex_t detachedLock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t detachedCondition = PTHREAD_COND_INITIALIZER;

static void record(int value) {
    if (orderCount < 8) order[orderCount++] = value;
}
static pthread_t workerThread;
static pthread_key_t key, deletedKey;
struct LocalObject;
static LocalObject &third();
struct LocalObject {
    int identifier;
    explicit LocalObject(int value) : identifier(value) {}
    ~LocalObject() {
        sameThread = sameThread && pthread_equal(pthread_self(), workerThread);
        if (tlvCount < 8) tlvLog[tlvCount++] = identifier;
        record(identifier);
        if (identifier == 2) (void)third().identifier;
    }
};
// Separate function-local values avoid a shared translation-unit initializer.
static LocalObject &first() { static thread_local LocalObject value(1); return value; }
static LocalObject &second() { static thread_local LocalObject value(2); return value; }
static LocalObject &third() { static thread_local LocalObject value(3); return value; }
static void keyDestructor(void *value) {
    sameThread = sameThread && pthread_equal(pthread_self(), workerThread);
    clearedBeforeKeyCall = clearedBeforeKeyCall && pthread_getspecific(key) == nullptr;
    intptr_t number = (intptr_t)value;
    if (keyCount < 8) keyLog[keyCount++] = (int)number;
    record((int)number);
    if (number == 7) (void)pthread_setspecific(key, (void *)(intptr_t)8);
    if (number == 8 && currentMode == Detached) {
        pthread_mutex_lock(&detachedLock);
        detachedDone = true;
        pthread_cond_signal(&detachedCondition);
        pthread_mutex_unlock(&detachedLock);
    }
}
static void deletedDestructor(void *) { ++deletedCalls; }
static void cleanup(void *value) {
    sameThread = sameThread && pthread_equal(pthread_self(), workerThread);
    record((int)(intptr_t)value);
}
static void cancelSelf() {
    int previous = -1;
    cancelSetupOK = pthread_setcancelstate(PTHREAD_CANCEL_DISABLE, &previous) == 0
        && previous == PTHREAD_CANCEL_ENABLE;
    pthread_cleanup_push(cleanup, (void *)(intptr_t)5);
    pthread_cleanup_push(cleanup, (void *)(intptr_t)6);
    cancelSetupOK = pthread_cancel(pthread_self()) == 0 && cancelSetupOK;
    pthread_testcancel();
    record(4);
    cancelSetupOK = pthread_setcancelstate(PTHREAD_CANCEL_ENABLE, &previous) == 0
        && previous == PTHREAD_CANCEL_DISABLE && cancelSetupOK;
    pthread_testcancel();
    pthread_cleanup_pop(0);
    pthread_cleanup_pop(0);
}
static void *worker(void *mode) {
    workerThread = pthread_self();
    (void)first().identifier;
    (void)second().identifier;
    if (pthread_setspecific(key, (void *)(intptr_t)7) != 0) return (void *)(intptr_t)1;
    if (pthread_setspecific(deletedKey, (void *)(intptr_t)9) != 0) return (void *)(intptr_t)2;
    if (pthread_key_delete(deletedKey) != 0) return (void *)(intptr_t)3;
    if ((intptr_t)mode == Exited) pthread_exit((void *)(intptr_t)0x2345);
    if ((intptr_t)mode == Cancelled) cancelSelf();
    return (void *)(intptr_t)0x1234;
}
static bool runCase(Mode mode) {
    currentMode = mode;
    tlvCount = keyCount = deletedCalls = orderCount = 0;
    sameThread = clearedBeforeKeyCall = true;
    cancelSetupOK = detachedDone = false;
    memset(order, 0, sizeof(order));
    memset(tlvLog, 0, sizeof(tlvLog));
    memset(keyLog, 0, sizeof(keyLog));
    int createKey = pthread_key_create(&key, keyDestructor);
    int createDeleted = pthread_key_create(&deletedKey, deletedDestructor);
    if (createKey != 0 || createDeleted != 0) {
        if (createKey == 0) (void)pthread_key_delete(key);
        if (createDeleted == 0) (void)pthread_key_delete(deletedKey);
        return false;
    }
    pthread_t tid;
    void *result = nullptr;
    pthread_attr_t detachedAttr;
    pthread_attr_t *attributes = nullptr;
    if (mode == Detached) {
        int attrInit = pthread_attr_init(&detachedAttr);
        int attrDetach = attrInit == 0
            ? pthread_attr_setdetachstate(&detachedAttr, PTHREAD_CREATE_DETACHED) : attrInit;
        if (attrDetach != 0) {
            if (attrInit == 0) pthread_attr_destroy(&detachedAttr);
            (void)pthread_key_delete(key);
            (void)pthread_key_delete(deletedKey);
            return false;
        }
        attributes = &detachedAttr;
    }
    int created = pthread_create(&tid, attributes, worker, (void *)(intptr_t)mode);
    if (attributes) pthread_attr_destroy(attributes);
    int waited = -1;
    if (created == 0) {
        if (mode == Detached) {
            pthread_mutex_lock(&detachedLock);
            waited = 0;
            while (!detachedDone && waited == 0) {
                const timespec timeout = {5, 0};
                waited = pthread_cond_timedwait_relative_np(&detachedCondition, &detachedLock, &timeout);
            }
            bool completed = detachedDone;
            pthread_mutex_unlock(&detachedLock);
            // A timed-out worker may still be writing the logs or using the keys.
            if (!completed) return false;
        } else {
            waited = pthread_join(tid, &result);
        }
    }
    bool mainIsolated = pthread_getspecific(key) == nullptr;
    bool resultOK = mode == Detached ? detachedDone
        : mode == Cancelled ? result == PTHREAD_CANCELED && cancelSetupOK
        : (intptr_t)result == (mode == Exited ? 0x2345 : 0x1234);
    bool expected = created == 0 && waited == 0 && resultOK
        && tlvCount == 3 && tlvLog[0] == 2 && tlvLog[1] == 3 && tlvLog[2] == 1
        && keyCount == 2 && keyLog[0] == 7 && keyLog[1] == 8
        && deletedCalls == 0 && sameThread && clearedBeforeKeyCall && mainIsolated;
    char line[256];
    int n = snprintf(line, sizeof(line),
        "C1_END mode=%d create=%d %s=%d result=%lx tlv=%d:%d,%d,%d key=%d:%d,%d deleted=%d same=%d cleared=%d main=%d ok=%d\n",
                mode, created, mode == Detached ? "wait" : "join", waited, (unsigned long)(uintptr_t)result,
        tlvCount, tlvLog[0], tlvLog[1], tlvLog[2], keyCount, keyLog[0], keyLog[1],
        deletedCalls, sameThread, clearedBeforeKeyCall, mainIsolated, expected);
    if (n > 0) (void)write(STDOUT_FILENO, line, (size_t)n < sizeof(line) ? (size_t)n : sizeof(line) - 1);
    n = snprintf(line, sizeof(line), "C1_ORDER mode=%d count=%d values=%d,%d,%d,%d,%d,%d,%d,%d\n",
        mode, orderCount, order[0], order[1], order[2], order[3], order[4], order[5], order[6], order[7]);
    if (n > 0) (void)write(STDOUT_FILENO, line, (size_t)n < sizeof(line) ? (size_t)n : sizeof(line) - 1);
    (void)pthread_key_delete(key);
    if (created != 0) (void)pthread_key_delete(deletedKey);
    return expected;
}

#define WRITE_MARKER(text) ((void)write(STDOUT_FILENO, text, sizeof(text) - 1))
struct ExitLocal {
    bool armed = false;
    ~ExitLocal() { if (armed) WRITE_MARKER("C1_PROCESS tlv\n"); }
};
static ExitLocal &exitLocal() { static thread_local ExitLocal value; return value; }
static void exitKey(void *) { WRITE_MARKER("C1_PROCESS key\n"); }
static void exitFirst() { WRITE_MARKER("C1_PROCESS atexit=first\n"); }
static void exitSecond() { WRITE_MARKER("C1_PROCESS atexit=second\n"); }

@implementation ViewController
- (void)finishProcessExit:(id)sender {
    (void)sender;
    pthread_key_t processKey;
    bool registered = pthread_key_create(&processKey, exitKey) == 0
        && pthread_setspecific(processKey, (void *)(intptr_t)1) == 0
        && atexit(exitFirst) == 0 && atexit(exitSecond) == 0;
    exitLocal().armed = true;
    if (registered) WRITE_MARKER("C1_PROCESS begin\n");
    else WRITE_MARKER("C1_PROCESS registration_failed\n");
    exit(0);
}
- (void)requestProcessExit:(id)sender {
    (void)sender;
    [self performSelector:@selector(finishProcessExit:) withObject:nil afterDelay:1.0];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(20, 160, 350, 80)];
    status.accessibilityIdentifier = @"pthreadlifecycle.status";
    status.numberOfLines = 0;
    bool returned = runCase(Returned);
    bool exited = runCase(Exited);
    bool cancelled = runCase(Cancelled);
    bool detached = runCase(Detached);
    bool passed = returned && exited && cancelled && detached;
    status.text = passed ? @"PTHREAD_LIFECYCLE_OK" : @"PTHREAD_LIFECYCLE_FAIL";
    [self.view addSubview:status];
    UIButton *exitButton = [UIButton buttonWithType:UIButtonTypeSystem];
    exitButton.frame = CGRectMake(20, 254, 350, 44);
    exitButton.accessibilityIdentifier = @"pthreadlifecycle.exit";
    [exitButton setTitle:@"Process exit" forState:UIControlStateNormal];
    [exitButton addTarget:self action:@selector(requestProcessExit:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:exitButton];
    const char *end = passed ? "C1_END_OK\n" : "C1_END_FAIL\n";
    (void)write(STDOUT_FILENO, end, strlen(end));
}
@end
