#import "Controllers.h"
#include <stdarg.h>
#include <stdio.h>

BOOL TBLogDisappear = NO;

void TBPrint(NSString *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    NSString *line = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    printf("%s\n", line.UTF8String);
    fflush(stdout);
}

@implementation TabController

- (void)addControls {
    UIButton *replace = [UIButton buttonWithType:UIButtonTypeSystem];
    replace.frame = CGRectMake(40, 200, 160, 44);
    [replace setTitle:@"Replace" forState:UIControlStateNormal];
    replace.accessibilityIdentifier = @"tb.replace";
    [replace addTarget:self.host action:@selector(replaceControllers:)
      forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:replace];

    UIButton *switchButton = [UIButton buttonWithType:UIButtonTypeSystem];
    switchButton.frame = CGRectMake(40, 260, 160, 44);
    [switchButton setTitle:@"Switch" forState:UIControlStateNormal];
    switchButton.accessibilityIdentifier = @"tb.switch";
    [switchButton addTarget:self.host action:@selector(switchInAppear:)
           forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:switchButton];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    UILabel *label = [[UILabel alloc] init];
    label.accessibilityIdentifier = @"tb.status";
    label.numberOfLines = 0;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    NSInteger selected = self.tabBarController ? (NSInteger)self.tabBarController.selectedIndex : 0;
    label.text = [NSString stringWithFormat:@"TB_DONE selected=%ld", (long)selected];
    [self.view addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:20],
        [label.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:40],
        [label.trailingAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-20],
    ]];
    self.statusLabel = label;
    if (self.host) {
        [self addControls];
    }
    TBPrint(@"TB_LOAD name=%@ selected=%ld", self.name ?: @"none", (long)selected);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    NSInteger selected = self.tabBarController ? (NSInteger)self.tabBarController.selectedIndex : 0;
    if (self.statusLabel) {
        self.statusLabel.text = [NSString stringWithFormat:@"TB_DONE selected=%ld", (long)selected];
    }
    TBPrint(@"TB_APPEAR name=%@ selected=%ld", self.name ?: @"none", (long)selected);
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (TBLogDisappear) {
        TBPrint(@"TB_GONE name=%@ selected=%ld", self.name ?: @"none",
                (long)(self.tabBarController ? self.tabBarController.selectedIndex : 0));
    }
}

@end

@implementation TabHostController

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (self.logHostAppearance) {
        TBPrint(@"TB_HOST_WILL index=%ld", (long)self.selectedIndex);
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.logHostAppearance) {
        TBPrint(@"TB_HOST_DID index=%ld", (long)self.selectedIndex);
    }
    if (self.switchInViewDidAppear) {
        self.switchInViewDidAppear = NO;
        TBPrint(@"TB_SWITCH_BEGIN index=%ld", (long)self.selectedIndex);
        self.selectedIndex = 1;
        TBPrint(@"TB_SWITCH_END index=%ld", (long)self.selectedIndex);
        [self.host updateLabels];
    }
}

@end
