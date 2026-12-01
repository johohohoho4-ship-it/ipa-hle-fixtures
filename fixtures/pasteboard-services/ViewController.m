#import "ViewController.h"
#import "PasteboardServices.h"

@interface ViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 120.0, 320.0, 40.0)];
    self.titleLabel.accessibilityIdentifier = @"pasteboardservices.title";
    self.titleLabel.text = @"Pasteboard and device";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:24.0];
    [self.view addSubview:self.titleLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 180.0, 320.0, 40.0)];
    self.statusLabel.accessibilityIdentifier = @"pasteboardservices.status";
    self.statusLabel.text = I11Measure();
    [self.view addSubview:self.statusLabel];
}

@end
