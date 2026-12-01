#import "ViewController.h"
#import "KeychainPersistence.h"

@interface ViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 120.0, 320.0, 40.0)];
    self.titleLabel.accessibilityIdentifier = @"keychainpersistence.title";
    self.titleLabel.text = @"Keychain restart";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:24.0];
    [self.view addSubview:self.titleLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 180.0, 320.0, 40.0)];
    self.statusLabel.accessibilityIdentifier = @"keychainpersistence.status";
    self.statusLabel.text = @"I6_READY";
    [self.view addSubview:self.statusLabel];

    UIButton *probe = [UIButton buttonWithType:UIButtonTypeSystem];
    probe.frame = CGRectMake(20.0, 240.0, 130.0, 44.0);
    [probe setTitle:@"Check Keychain" forState:UIControlStateNormal];
    [probe addTarget:self action:@selector(checkKeychain:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:probe];
}

- (void)checkKeychain:(UIButton *)sender {
    self.statusLabel.text = I6Measure();
}

@end
