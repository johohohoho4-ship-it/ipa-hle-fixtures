#import "AppDelegate.h"
#import "ViewController.h"
#include <stdio.h>

@interface ViewController ()
@property(nonatomic, strong) UILabel *valueLabel;
@end

@implementation ViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    printf("F1R_VC phase=%s event=load value=%ld\n", RestorationPhase(), (long)self.value);
    self.view.backgroundColor = UIColor.whiteColor;
    self.valueLabel = [[UILabel alloc] initWithFrame:CGRectMake(28, 132, 320, 44)];
    self.valueLabel.accessibilityIdentifier = @"restoration.value";
    [self.view addSubview:self.valueLabel];
    self.value = self.value;
    UIButton *change = [UIButton buttonWithType:UIButtonTypeSystem];
    change.frame = CGRectMake(28, 202, 200, 44);
    [change setTitle:@"Change value" forState:UIControlStateNormal];
    change.accessibilityIdentifier = @"restoration.change";
    [change addTarget:self action:@selector(changeValue:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:change];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    printf("F1R_VC phase=%s event=appear value=%ld\n", RestorationPhase(), (long)self.value);
}
- (void)setValue:(NSInteger)value {
    _value = value;
    self.valueLabel.text = [NSString stringWithFormat:@"Value: %ld", (long)value];
}
- (void)changeValue:(id)sender {
    self.value = 37;
    printf("F1R_VC phase=%s event=change value=37\n", RestorationPhase());
}
+ (UIViewController *)viewControllerWithRestorationIdentifierPath:(NSArray<NSString *> *)path coder:(NSCoder *)coder {
    printf("F1R_VC phase=%s event=factory depth=%lu id=%s\n", RestorationPhase(),
           (unsigned long)path.count, path.lastObject.UTF8String);
    AppDelegate *delegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
    return [path.lastObject isEqualToString:@"root"] ? delegate.window.rootViewController : nil;
}
- (void)encodeRestorableStateWithCoder:(NSCoder *)coder {
    [super encodeRestorableStateWithCoder:coder];
    [coder encodeInteger:self.value forKey:@"value"];
    printf("F1R_VC phase=%s event=encode value=%ld secure=%d\n", RestorationPhase(), (long)self.value,
           coder.requiresSecureCoding);
}
- (void)decodeRestorableStateWithCoder:(NSCoder *)coder {
    [super decodeRestorableStateWithCoder:coder];
    self.value = [coder decodeIntegerForKey:@"value"];
    printf("F1R_VC phase=%s event=decode value=%ld secure=%d\n", RestorationPhase(), (long)self.value,
           coder.requiresSecureCoding);
}
- (void)applicationFinishedRestoringState {
    [super applicationFinishedRestoringState];
    printf("F1R_VC phase=%s event=finished value=%ld\n", RestorationPhase(), (long)self.value);
}
@end
