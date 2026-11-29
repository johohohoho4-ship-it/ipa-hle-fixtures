#import "ViewController.h"

#import <stddef.h>
#import <stdio.h>
#import <string.h>
#import <unistd.h>

// C6: NSLog and +[NSString stringWithFormat:] carry their anonymous arguments
// on the Apple-arm64 stack. Every case below formats a value in the guest and
// compares it with the literal the same expression must produce on Darwin, so
// a wrong varargs slot, a wrong promotion or a wrong length modifier fails
// inside the app as a C6_MISMATCH line. The observed line is written with
// write(1, ...) so the bytes are exact; the parallel NSLog cases exercise the
// NSLog/NSLogv entry point and are compared after their timestamp prefix.

#if TARGET_OS_SIMULATOR
extern int sSavedStderrFd;
#endif

static int sChecks;
static int sFailures;
static __unsafe_unretained UILabel *sStatusLabel;

static void emit_text(const char *text) {
    size_t remaining = strlen(text);
    const char *cursor = text;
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

static void emit_string(NSString *text) {
    const char *bytes = text.UTF8String;
    emit_text(bytes != NULL ? bytes : "(null)");
}

static void expect(NSString *actual, NSString *expected) {
    sChecks += 1;
    emit_string(actual);
    if (![actual isEqualToString:expected]) {
        sFailures += 1;
        NSString *mismatch = [NSString stringWithFormat:@"C6_MISMATCH expected=%@", expected];
        emit_string(mismatch);
    }
}

@interface ViewController ()
- (void)runFormatChecks;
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
    title.accessibilityIdentifier = @"c6.title";
    title.text = @"NSLog / stringWithFormat:";
    title.font = [UIFont systemFontOfSize:24 weight:UIFontWeightBold];
    [content addArrangedSubview:title];

    UILabel *status = [[UILabel alloc] init];
    status.accessibilityIdentifier = @"c6.status";
    status.text = @"C6-Prüfung läuft …";
    status.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    [content addArrangedSubview:status];
    sStatusLabel = status;

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintGreaterThanOrEqualToAnchor:safeArea.leadingAnchor constant:20],
        [content.trailingAnchor constraintLessThanOrEqualToAnchor:safeArea.trailingAnchor constant:-20],
        [content.centerYAnchor constraintEqualToAnchor:safeArea.centerYAnchor]
    ]];

    [self runFormatChecks];
}

- (void)runFormatChecks {
    // --- +[NSString stringWithFormat:] with integer and mixed arguments ---
    expect([NSString stringWithFormat:@"C6_FMT 01 int=%d", 42],
           @"C6_FMT 01 int=42");
    expect([NSString stringWithFormat:@"C6_FMT 02 long=%ld", (long)-1234567890],
           @"C6_FMT 02 long=-1234567890");
    expect([NSString stringWithFormat:@"C6_FMT 03 longlong=%lld", 9007199254740993LL],
           @"C6_FMT 03 longlong=9007199254740993");
    expect([NSString stringWithFormat:@"C6_FMT 04 unsigned=%u", 4294967295U],
           @"C6_FMT 04 unsigned=4294967295");
    expect([NSString stringWithFormat:@"C6_FMT 05 hex=%x upper=%X", 0x12345678U, 0xDEADBEEFU],
           @"C6_FMT 05 hex=12345678 upper=DEADBEEF");
    expect([NSString stringWithFormat:@"C6_FMT 06 octal=%o", 0755],
           @"C6_FMT 06 octal=755");
    expect([NSString stringWithFormat:@"C6_FMT 07 padding=[%5d][%-5d][%05d][%+d][% d]",
                                      42, 42, 42, 42, 42],
           @"C6_FMT 07 padding=[   42][42   ][00042][+42][ 42]");
    expect([NSString stringWithFormat:@"C6_FMT 08 intprec=[%.5d][%8.3d]", 42, 42],
           @"C6_FMT 08 intprec=[00042][     042]");
    expect([NSString stringWithFormat:@"C6_FMT 09 signs=[%d][%+d][% d]", -42, 42, 42],
           @"C6_FMT 09 signs=[-42][+42][ 42]");

    // --- doubles: promoted to the 8-byte slot, read from the v-register/stack split ---
    expect([NSString stringWithFormat:@"C6_FMT 10 doubles=[%.3f][%8.2f][%e][%g]",
                                      3.14159265, 3.14159265, 12345.678, 0.0001234],
           @"C6_FMT 10 doubles=[3.142][    3.14][1.234568e+04][0.0001234]");
    expect([NSString stringWithFormat:@"C6_FMT 11 wide=[%-6.2f|%6.2f|%06.2f]", 2.5, 2.5, 2.5],
           @"C6_FMT 11 wide=[2.50  |  2.50|002.50]");
    expect([NSString stringWithFormat:@"C6_FMT 12 float=%.1f/%.4f", (double)1.5f, 0.1],
           @"C6_FMT 12 float=1.5/0.1000");

    // --- objects, C strings, characters and percent ---
    expect([NSString stringWithFormat:@"C6_FMT 13 object=%@", @"Grüße, Ölpreis: 12 €"],
           @"C6_FMT 13 object=Grüße, Ölpreis: 12 €");
    expect([NSString stringWithFormat:@"C6_FMT 14 number=%@", @(7)],
           @"C6_FMT 14 number=7");
    expect([NSString stringWithFormat:@"C6_FMT 15 cstring=[%s]", "Oel"],
           @"C6_FMT 15 cstring=[Oel]");
    expect([NSString stringWithFormat:@"C6_FMT 16 char=[%c]", 'A'],
           @"C6_FMT 16 char=[A]");
    expect([NSString stringWithFormat:@"C6_FMT 17 percent=100%%"], @"C6_FMT 17 percent=100%");
    expect([NSString stringWithFormat:@"C6_FMT 18 nil=%@", nil], @"C6_FMT 18 nil=(null)");

    // --- positional and mixed arguments in one format ---
    expect([NSString stringWithFormat:@"C6_FMT 19 positional=[%2$@/%1$d]", 7, @"zwei"],
           @"C6_FMT 19 positional=[zwei/7]");
    expect([NSString stringWithFormat:@"C6_FMT 20 positional=[%3$@ %1$d %2$.1f]", 7, 2.5, @"drei"],
           @"C6_FMT 20 positional=[drei 7 2.5]");
    expect([NSString stringWithFormat:@"C6_FMT 21 mixed=%d/%.2f/%@/%s/%X",
                                      42, 2.5, @"Grüße", "Oel", 0xBEEF],
           @"C6_FMT 21 mixed=42/2.50/Grüße/Oel/BEEF");

    // --- size/pointer-sized lengths and string precision ---
    expect([NSString stringWithFormat:@"C6_FMT 22 sizes=[%zu][%td]", (size_t)123456789, (ptrdiff_t)-7],
           @"C6_FMT 22 sizes=[123456789][-7]");
    expect([NSString stringWithFormat:@"C6_FMT 23 precision=[%10.4s][%.3s]", "abcdefgh", "abcdef"],
           @"C6_FMT 23 precision=[      abcd][abc]");

    // --- umlauts in the format and in the argument, unichar specifiers ---
    expect([NSString stringWithFormat:@"C6_FMT 24 text=%@ – %d Grüße", @"Ölpreis", 12],
           @"C6_FMT 24 text=Ölpreis – 12 Grüße");
    expect([NSString stringWithFormat:@"C6_FMT 25 unichar=[%C][%S]",
                                      (unichar)0x00D6, (const unichar *)u"Grüße"],
           @"C6_FMT 25 unichar=[Ö][Grüße]");

    // --- NSLog: the same kind of arguments through NSLog/NSLogv ---
    NSLog(@"C6_LOG 01 int=%d double=%.2f object=%@", 42, 2.5, @"Grüße");
    NSLog(@"C6_LOG 02 longlong=%lld hex=%X string=%s", 9007199254740993LL, 0xDEADBEEF, "Oel");
    NSLog(@"C6_LOG 03 positional=%2$@/%1$d", 7, @"zwei");
    NSLog(@"C6_LOG 04 padding=[%5d][%-5d][%05d] float=%8.2f", 42, 42, 42, 3.14159265);
    NSLog(@"C6_LOG 05 text=%@ percent=100%% char=%c", @"Grüße, Ölpreis: 12 €", 'A');

    // Restore the XCTest framework's stderr so its later accessibility log
    // does not flood the captured console file; the NSLog lines above are
    // already written synchronously.
#if TARGET_OS_SIMULATOR
    if (sSavedStderrFd >= 0) {
        fflush(stdout);
        dup2(sSavedStderrFd, STDERR_FILENO);
        close(sSavedStderrFd);
        sSavedStderrFd = -1;
    }
#endif

    NSString *summary = [NSString stringWithFormat:@"C6_CHECK checks=%d fail=%d", sChecks, sFailures];
    emit_string(summary);
    BOOL ok = sChecks == 25 && sFailures == 0;
    emit_text(ok ? "C6_FMT_OK" : "C6_FMT_FAIL");
    sStatusLabel.text = ok ? @"C6_FMT_OK" : @"C6_FMT_FAIL";
}

@end
