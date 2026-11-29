#import "ViewController.h"
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

// P3-12 probes: cancellation of blocked waits (cond_wait, sleep, join), the
// non-cancelable-looking pthread_cond_timedwait_relative_np and fcntl(F_GETFL)
// with an open cancel; and the iOS SDK's SYS_* numbers for the HLE's table.

static pthread_mutex_t waitLock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t waitCond = PTHREAD_COND_INITIALIZER;
static pthread_mutex_t gateLock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t gateCond = PTHREAD_COND_INITIALIZER;
static int gate;

static void emit(const char *format, ...) {
    char buffer[256];
    va_list args;
    va_start(args, format);
    int n = vsnprintf(buffer, sizeof(buffer), format, args);
    va_end(args);
    if (n > 0) (void)write(STDOUT_FILENO, buffer, (size_t)n < sizeof(buffer) ? (size_t)n : sizeof(buffer) - 1);
}

static void openGate(void) {
    pthread_mutex_lock(&gateLock);
    gate = 1;
    pthread_cond_broadcast(&gateCond);
    pthread_mutex_unlock(&gateLock);
}

static void closeGate(void) {
    pthread_mutex_lock(&gateLock);
    gate = 0;
    pthread_mutex_unlock(&gateLock);
}

static void waitGate(void) {
    pthread_mutex_lock(&gateLock);
    while (!gate) pthread_cond_wait(&gateCond, &gateLock);
    pthread_mutex_unlock(&gateLock);
}

static long milliseconds(struct timespec start, struct timespec end) {
    return (end.tv_sec - start.tv_sec) * 1000L + (end.tv_nsec - start.tv_nsec) / 1000000L;
}

// 1. Cancel inside pthread_cond_wait: the mutex is reacquired before the
//    cleanup handlers run (Darwin's __pthread_cond_wait), handlers run LIFO.
static int condHeld = -1;
static void condUnlock(void *) {
    int locked = pthread_mutex_trylock(&waitLock);
    condHeld = locked == EBUSY;                 // wait reacquired it before the cleanups
    pthread_mutex_unlock(&waitLock);            // ours either way: the trylock or the wait
    emit("C1C_COND cleanup=2 held=%d\n", condHeld);
}
static void condPrint(void *) { emit("C1C_COND cleanup=1\n"); }
static void *condWorker(void *) {
    pthread_mutex_lock(&waitLock);
    pthread_cleanup_push(condPrint, NULL);
    pthread_cleanup_push(condUnlock, NULL);
    emit("C1C_COND enter\n");
    openGate();
    pthread_cond_wait(&waitCond, &waitLock);
    pthread_cleanup_pop(0);
    pthread_cleanup_pop(0);
    pthread_mutex_unlock(&waitLock);
    return NULL;
}

// 2. Cancel inside sleep(3): sleep is a cancellation point.
static void sleepPrint(void *) { emit("C1C_SLEEP cleanup=1\n"); }
static void *sleepWorker(void *) {
    pthread_cleanup_push(sleepPrint, NULL);
    emit("C1C_SLEEP enter\n");
    openGate();
    sleep(30);
    pthread_cleanup_pop(0);
    return NULL;
}

// 3. Cancel a thread blocked in pthread_join.
static pthread_t joinTarget;
static void joinPrint(void *) { emit("C1C_JOIN cleanup=1\n"); }
static void *targetWorker(void *) {
    sleep(1);
    return (void *)(intptr_t)7;
}
static void *joinWorker(void *) {
    pthread_cleanup_push(joinPrint, NULL);
    emit("C1C_JOIN enter\n");
    openGate();
    void *result = NULL;
    pthread_join(joinTarget, &result);
    pthread_cleanup_pop(0);
    return result;
}

// 4. pthread_cond_timedwait_relative_np with an open cancel: does it return 0
//    (cancellation point) or run out its timeout (not a cancellation point)?
static void relPrint(void *) {
    pthread_mutex_unlock(&waitLock);            // the timedwait reacquired it before the cleanup
    emit("C1C_REL cleanup=1\n");
}
static void *relWorker(void *) {
    pthread_mutex_lock(&waitLock);
    pthread_cleanup_push(relPrint, NULL);
    emit("C1C_REL enter\n");
    openGate();
    struct timespec timeout = {0, 300 * 1000 * 1000};
    struct timespec start, end;
    clock_gettime(CLOCK_MONOTONIC, &start);
    int result = pthread_cond_timedwait_relative_np(&waitCond, &waitLock, &timeout);
    clock_gettime(CLOCK_MONOTONIC, &end);
    emit("C1C_REL ret=%d fast=%d\n", result, milliseconds(start, end) < 100);
    pthread_cleanup_pop(0);
    pthread_mutex_unlock(&waitLock);
    return NULL;
}

// 4b. The same wait with cancellation disabled.
static void *relOffWorker(void *) {
    pthread_setcancelstate(PTHREAD_CANCEL_DISABLE, NULL);
    pthread_mutex_lock(&waitLock);
    emit("C1C_REL off_enter\n");
    openGate();
    struct timespec timeout = {0, 300 * 1000 * 1000};
    int result = pthread_cond_timedwait_relative_np(&waitCond, &waitLock, &timeout);
    emit("C1C_REL off_ret=%d\n", result);
    pthread_mutex_unlock(&waitLock);
    pthread_setcancelstate(PTHREAD_CANCEL_ENABLE, NULL);
    return NULL;
}

// 5. fcntl(F_GETFL) with an open cancel: XNU's sys_fcntl tests cancellation
//    before every command (kern_descrip.c), so a pending cancel should end the
//    thread inside the call.
static void fcntlPrint(void *) { emit("C1C_FCNTL cleanup=1\n"); }
static void *fcntlWorker(void *) {
    int fd = open("/dev/null", O_RDONLY);
    pthread_cleanup_push(fcntlPrint, NULL);
    emit("C1C_FCNTL enter fd=%d\n", fd >= 0);
    (void)pthread_cancel(pthread_self());
    int result = fcntl(fd, F_GETFL, 0);
    emit("C1C_FCNTL returned=%d\n", result);
    pthread_testcancel();
    pthread_cleanup_pop(0);
    if (fd >= 0) close(fd);
    return NULL;
}

#define SYS_LINE(name) emit("C1C_SYS " #name "=%d\n", (int)(name))
static void printSyscallNumbers(void) {
#if defined(SYS_exit)
    SYS_LINE(SYS_exit);
#endif
#if defined(SYS_read)
    SYS_LINE(SYS_read);
#endif
#if defined(SYS_write)
    SYS_LINE(SYS_write);
#endif
#if defined(SYS_open)
    SYS_LINE(SYS_open);
#endif
#if defined(SYS_close)
    SYS_LINE(SYS_close);
#endif
#if defined(SYS_unlink)
    SYS_LINE(SYS_unlink);
#endif
#if defined(SYS_chmod)
    SYS_LINE(SYS_chmod);
#endif
#if defined(SYS_utimes)
    SYS_LINE(SYS_utimes);
#endif
#if defined(SYS_mkdir)
    SYS_LINE(SYS_mkdir);
#endif
#if defined(SYS_rename)
    SYS_LINE(SYS_rename);
#endif
#if defined(SYS_getpid)
    SYS_LINE(SYS_getpid);
#endif
#if defined(SYS_getuid)
    SYS_LINE(SYS_getuid);
#endif
#if defined(SYS_geteuid)
    SYS_LINE(SYS_geteuid);
#endif
#if defined(SYS_getgid)
    SYS_LINE(SYS_getgid);
#endif
#if defined(SYS_getegid)
    SYS_LINE(SYS_getegid);
#endif
#if defined(SYS_access)
    SYS_LINE(SYS_access);
#endif
#if defined(SYS_gettimeofday)
    SYS_LINE(SYS_gettimeofday);
#endif
#if defined(SYS_stat64)
    SYS_LINE(SYS_stat64);
#endif
#if defined(SYS_fstat64)
    SYS_LINE(SYS_fstat64);
#endif
#if defined(SYS_lstat64)
    SYS_LINE(SYS_lstat64);
#endif
#if defined(SYS_getdirentries64)
    SYS_LINE(SYS_getdirentries64);
#endif
#if defined(SYS_getrlimit)
    SYS_LINE(SYS_getrlimit);
#endif
#if defined(SYS_lseek)
    SYS_LINE(SYS_lseek);
#endif
#if defined(SYS_mmap)
    SYS_LINE(SYS_mmap);
#endif
#if defined(SYS_msync)
    SYS_LINE(SYS_msync);
#endif
#if defined(SYS_sysctl)
    SYS_LINE(SYS_sysctl);
#endif
#if defined(SYS_munmap)
    SYS_LINE(SYS_munmap);
#endif
#if defined(SYS_mprotect)
    SYS_LINE(SYS_mprotect);
#endif
#if defined(SYS_madvise)
    SYS_LINE(SYS_madvise);
#endif
#if defined(SYS_ioctl)
    SYS_LINE(SYS_ioctl);
#endif
#if defined(SYS_fcntl)
    SYS_LINE(SYS_fcntl);
#endif
#if defined(SYS_fcntl_nocancel)
    SYS_LINE(SYS_fcntl_nocancel);
#endif
#if defined(SYS_fchmod)
    SYS_LINE(SYS_fchmod);
#endif
#if defined(SYS_futimes)
    SYS_LINE(SYS_futimes);
#endif
#if defined(SYS_thread_selfid)
    SYS_LINE(SYS_thread_selfid);
#endif
#if defined(SYS_getentropy)
    SYS_LINE(SYS_getentropy);
#endif
#if defined(SYS_socket)
    SYS_LINE(SYS_socket);
#endif
#if defined(SYS_connect)
    SYS_LINE(SYS_connect);
#endif
#if defined(SYS_getsockopt)
    SYS_LINE(SYS_getsockopt);
#endif
#if defined(SYS_poll)
    SYS_LINE(SYS_poll);
#endif
#if defined(SYS_kqueue)
    SYS_LINE(SYS_kqueue);
#endif
#if defined(SYS_kevent)
    SYS_LINE(SYS_kevent);
#endif
#if defined(SYS_pipe)
    SYS_LINE(SYS_pipe);
#endif
#if defined(SYS_dup)
    SYS_LINE(SYS_dup);
#endif
#if defined(SYS_dup2)
    SYS_LINE(SYS_dup2);
#endif
#if defined(SYS_bsdthread_create)
    SYS_LINE(SYS_bsdthread_create);
#endif
#if defined(SYS_bsdthread_terminate)
    SYS_LINE(SYS_bsdthread_terminate);
#endif
#if defined(SYS_bsdthread_register)
    SYS_LINE(SYS_bsdthread_register);
#endif
#if defined(SYS_statfs64)
    SYS_LINE(SYS_statfs64);
#endif
#if defined(SYS_faccessat)
    SYS_LINE(SYS_faccessat);
#endif
#if defined(SYS_mkdirat)
    SYS_LINE(SYS_mkdirat);
#endif
#if defined(SYS_linkat)
    SYS_LINE(SYS_linkat);
#endif
#if defined(SYS_symlinkat)
    SYS_LINE(SYS_symlinkat);
#endif
#if defined(SYS_renameat)
    SYS_LINE(SYS_renameat);
#endif
#if defined(SYS_unlinkat)
    SYS_LINE(SYS_unlinkat);
#endif
#if defined(SYS_fstatat64)
    SYS_LINE(SYS_fstatat64);
#endif
#if defined(SYS_copyfile)
    SYS_LINE(SYS_copyfile);
#endif
#if defined(SYS_open_nocancel)
    SYS_LINE(SYS_open_nocancel);
#endif
#if defined(SYS_close_nocancel)
    SYS_LINE(SYS_close_nocancel);
#endif
#if defined(SYS_openat)
    SYS_LINE(SYS_openat);
#endif
#if defined(SYS_openat_nocancel)
    SYS_LINE(SYS_openat_nocancel);
#endif
#if defined(SYS_readlink)
    SYS_LINE(SYS_readlink);
#endif
}

@implementation ViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(20, 160, 350, 80)];
    status.accessibilityIdentifier = @"pthreadcancel.status";
    status.numberOfLines = 0;

    bool passed = true;
    pthread_t thread;
    void *result = NULL;
    int created;

    // 1. cond_wait
    closeGate();
    created = pthread_create(&thread, NULL, condWorker, NULL);
    if (created == 0) waitGate();
    if (created != 0) { emit("C1C_COND create_failed=%d\n", created); passed = false; }
    else {
        (void)pthread_cancel(thread);
        int joined = pthread_join(thread, &result);
        bool cancelled = joined == 0 && result == PTHREAD_CANCELED;
        emit("C1C_COND join=%d held=%d\n", cancelled, condHeld);
        passed = passed && cancelled && condHeld == 1;
    }

    // 2. sleep
    closeGate();
    created = pthread_create(&thread, NULL, sleepWorker, NULL);
    if (created == 0) waitGate();
    if (created != 0) { emit("C1C_SLEEP create_failed=%d\n", created); passed = false; }
    else {
        (void)pthread_cancel(thread);
        int joined = pthread_join(thread, &result);
        bool cancelled = joined == 0 && result == PTHREAD_CANCELED;
        emit("C1C_SLEEP join=%d\n", cancelled);
        passed = passed && cancelled;
    }

    // 3. join
    closeGate();
    created = pthread_create(&joinTarget, NULL, targetWorker, NULL);
    if (created == 0) {
        created = pthread_create(&thread, NULL, joinWorker, NULL);
        if (created == 0) waitGate();
    }
    if (created != 0) { emit("C1C_JOIN create_failed=%d\n", created); passed = false; }
    else {
        (void)pthread_cancel(thread);
        int joined = pthread_join(thread, &result);
        bool cancelled = joined == 0 && result == PTHREAD_CANCELED;
        void *target = NULL;
        int targetJoined = pthread_join(joinTarget, &target);
        emit("C1C_JOIN join=%d target=%d\n", cancelled, targetJoined == 0 && target == (void *)(intptr_t)7);
        passed = passed && cancelled && target == (void *)(intptr_t)7;
    }

    // 4. relative_np with an open cancel, and with cancel disabled
    closeGate();
    created = pthread_create(&thread, NULL, relWorker, NULL);
    if (created == 0) waitGate();
    if (created != 0) { emit("C1C_REL create_failed=%d\n", created); passed = false; }
    else {
        (void)pthread_cancel(thread);
        int joined = pthread_join(thread, &result);
        emit("C1C_REL join=%d canceled=%d\n", joined == 0, result == PTHREAD_CANCELED);
    }
    closeGate();
    created = pthread_create(&thread, NULL, relOffWorker, NULL);
    if (created == 0) waitGate();
    if (created != 0) { emit("C1C_REL off_create_failed=%d\n", created); passed = false; }
    else {
        (void)pthread_cancel(thread);
        int joined = pthread_join(thread, &result);
        emit("C1C_REL off_join=%d canceled=%d\n", joined == 0, result == PTHREAD_CANCELED);
    }

    // 5. fcntl(F_GETFL) with an open cancel
    created = pthread_create(&thread, NULL, fcntlWorker, NULL);
    if (created == 0) {
        int joined = pthread_join(thread, &result);
        emit("C1C_FCNTL join=%d canceled=%d\n", joined == 0, result == PTHREAD_CANCELED);
        passed = passed && joined == 0 && result == PTHREAD_CANCELED;
    } else {
        emit("C1C_FCNTL create_failed=%d\n", created);
        passed = false;
    }

    printSyscallNumbers();
    emit("C1C_DONE ok=%d\n", passed);
    status.text = passed ? @"PTHREAD_CANCEL_OK" : @"PTHREAD_CANCEL_FAIL";
    [self.view addSubview:status];
}
@end
