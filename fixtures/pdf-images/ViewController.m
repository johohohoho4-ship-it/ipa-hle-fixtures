#import "ViewController.h"
#import "PDFImages.h"

@interface ViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 120.0, 320.0, 40.0)];
    self.titleLabel.accessibilityIdentifier = @"pdfimages.title";
    self.titleLabel.text = @"PDF vector image";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:24.0];
    [self.view addSubview:self.titleLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 180.0, 320.0, 40.0)];
    self.statusLabel.accessibilityIdentifier = @"pdfimages.status";
    UIImage *image = G4MeasurePDFImages();
    self.statusLabel.text = image ? @"G4_PDF_DONE" : @"G4_PDF_FAIL";
    [self.view addSubview:self.statusLabel];

    UIImageView *small = [[UIImageView alloc] initWithImage:image];
    small.frame = CGRectMake(20.0, 250.0, 40.0, 24.0);
    [self.view addSubview:small];

    UIImageView *large = [[UIImageView alloc] initWithImage:image];
    large.frame = CGRectMake(20.0, 310.0, 200.0, 120.0);
    [self.view addSubview:large];
}

@end
