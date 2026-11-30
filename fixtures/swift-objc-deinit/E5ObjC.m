#import "E5ObjC.h"

#include <stdio.h>
#include <string.h>
#include <unistd.h>

void e5_log(const char *text) {
    if (text == NULL) {
        return;
    }
    size_t length = strlen(text);
    (void)write(STDOUT_FILENO, text, length);
    (void)write(STDOUT_FILENO, "\n", 1);
}

int e5_retain_count(id object) {
    if (object == nil) {
        return 0;
    }
    return (int)CFGetRetainCount((__bridge CFTypeRef)object);
}

void e5_log_count(const char *tag, id object) {
    char buffer[160];
    snprintf(buffer, sizeof(buffer), "%s count=%d", tag ? tag : "E5_COUNT", e5_retain_count(object));
    e5_log(buffer);
}

void e5_retain(id object) {
    if (object != nil) {
        (void)CFRetain((__bridge CFTypeRef)object);
    }
}

void e5_release(id object) {
    if (object != nil) {
        CFRelease((__bridge CFTypeRef)object);
    }
}

@implementation E5Root

- (void)dealloc {
    e5_log("E5_DEINIT E5Root");
}

@end

@implementation E5Middle

- (void)dealloc {
    e5_log("E5_DEINIT E5Middle");
}

@end
