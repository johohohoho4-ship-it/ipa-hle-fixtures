#import "ViewController.h"

@interface ViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 120.0, 320.0, 40.0)];
    self.titleLabel.accessibilityIdentifier = @"numberformatterstyles.title";
    self.titleLabel.text = @"NSNumberFormatter styles";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:24.0];
    [self.view addSubview:self.titleLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 180.0, 320.0, 40.0)];
    self.statusLabel.accessibilityIdentifier = @"numberformatterstyles.status";
    self.statusLabel.text = @"D7_NF_DONE";
    [self.view addSubview:self.statusLabel];
}

@end
