#import <UIKit/UIKit.h>

@interface E5Root : UIViewController
@end

@interface E5Middle : E5Root
@end

void e5_log(const char *text);
void e5_log_count(const char *tag, id object);
void e5_mark(int code);
void e5_mark_count(int code, id object);
void e5_retain(id object);
void e5_release(id object);
