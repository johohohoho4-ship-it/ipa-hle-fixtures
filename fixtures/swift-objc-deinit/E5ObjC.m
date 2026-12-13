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

static const char *e5_text(int code) {
    switch (code) {
        case 0: return "E5_START";
        case 1: return "E5_CAST_MIDDLE=1";
        case 2: return "E5_CAST_MIDDLE=0";
        case 3: return "E5_CAST_CONTROLLER=1";
        case 4: return "E5_CAST_CONTROLLER=0";
        case 5: return "E5_COUNT_INITIAL";
        case 6: return "E5_COUNT_RETAINED";
        case 7: return "E5_COUNT_RELEASED";
        case 8: return "E5_RELEASE_BEGIN";
        case 9: return "E5_RELEASE_END";
        case 10: return "E5_DONE";
        case 11: return "E5_DEINIT E5Leaf";
        case 12: return "E5_CAST_PROBE=0";
        case 13: return "E5_CAST_PROBE=1";
        default: return "E5_UNKNOWN";
    }
}

void e5_mark(int code) {
    e5_log(e5_text(code));
}

void e5_mark_count(int code, id object) {
    e5_log_count(e5_text(code), object);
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
    [super dealloc];
}

@end

@implementation E5Middle

- (void)dealloc {
    e5_log("E5_DEINIT E5Middle");
    [super dealloc];
}

@end
