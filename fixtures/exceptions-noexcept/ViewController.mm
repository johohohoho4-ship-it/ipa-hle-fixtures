#import "ViewController.h"

#import <stdexcept>
#include <stdarg.h>
#include <stdio.h>

// C7: a deliberate throw out of a function that is declared `noexcept` (i.e.
// `noexcept(true)`). Natively the throw calls std::terminate and aborts the
// app. The fixture prints the two markers before the call; the XCUITest taps
// the button and waits for the app to stop running.

static void ex3n_line(const char *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    vprintf(format, arguments);
    va_end(arguments);
    printf("\n");
    fflush(stdout);
}

static void throwingNoexcept() noexcept {
    throw std::runtime_error("noexcept");
}

@interface ViewController ()
@property (nonatomic, strong) UILabel *status;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Exceptions noexcept";
    title.accessibilityIdentifier = @"ex3n.title";
    title.font = [UIFont boldSystemFontOfSize:24];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:title];

    UILabel *status = [[UILabel alloc] init];
    status.text = @"ready";
    status.accessibilityIdentifier = @"ex3n.status";
    status.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:status];
    self.status = status;

    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:@"Throw from noexcept" forState:UIControlStateNormal];
    button.accessibilityIdentifier = @"ex3n.throw";
    [button addTarget:self action:@selector(throwFromNoexcept) forControlEvents:UIControlEventTouchUpInside];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:button];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [title.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:20],
        [title.topAnchor constraintEqualToAnchor:safe.topAnchor constant:40],
        [status.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [status.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:12],
        [button.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [button.topAnchor constraintEqualToAnchor:status.bottomAnchor constant:24],
    ]];

    ex3n_line("EX3N_START");
    ex3n_line("EX3N_READY=1");
}

- (void)throwFromNoexcept {
    ex3n_line("EX3N_CALL=noexcept");
    throwingNoexcept();                 // std::terminate -> SIGABRT, never returns
    ex3n_line("EX3N_AFTER=unreachable");
}

@end
