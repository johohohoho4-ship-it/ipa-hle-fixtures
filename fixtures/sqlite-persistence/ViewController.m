#import "ViewController.h"
#import "SQLitePersistence.h"

@interface ViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 120.0, 320.0, 40.0)];
    self.titleLabel.accessibilityIdentifier = @"sqlitepersistence.title";
    self.titleLabel.text = @"SQLite restart";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:24.0];
    [self.view addSubview:self.titleLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 180.0, 320.0, 40.0)];
    self.statusLabel.accessibilityIdentifier = @"sqlitepersistence.status";
    self.statusLabel.text = @"SQ_READY";
    [self.view addSubview:self.statusLabel];

    UIButton *probe = [UIButton buttonWithType:UIButtonTypeSystem];
    probe.frame = CGRectMake(20.0, 240.0, 130.0, 44.0);
    [probe setTitle:@"Run SQLite" forState:UIControlStateNormal];
    [probe addTarget:self action:@selector(runSQLite:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:probe];
}

- (void)runSQLite:(UIButton *)sender {
    self.statusLabel.text = SQMeasure();
}

@end
