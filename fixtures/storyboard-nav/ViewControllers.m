#import "ViewControllers.h"
#include <stdio.h>

@implementation BadgeView
@end

@implementation CardOwner
@end

@implementation NavCustomSegue
- (void)perform {
    printf("SB_REST custom perform id=%s source=%s dest=%s\n",
           self.identifier.UTF8String, object_getClassName(self.sourceViewController),
           object_getClassName(self.destinationViewController));
    UINavigationController *nav = self.sourceViewController.navigationController;
    [nav pushViewController:self.destinationViewController animated:NO];
}
@end

@interface NavRootViewController ()
@property(nonatomic, strong) UISlider *restSlider;
@property(nonatomic, strong) UIStepper *restStepper;
@property(nonatomic, strong) UISegmentedControl *restSegments;
@property(nonatomic, strong) UIProgressView *restProgress;
@property(nonatomic, strong) UIPageControl *restPages;
@property(nonatomic, strong) UIActivityIndicatorView *restActivity;
@property(nonatomic, strong) UIDatePicker *restDate;
@property(nonatomic, strong) UISearchBar *restSearch;
@end

static void Log(const char *who, const char *what, UIViewController *vc) {
    printf("SB_EVENT %s %s nav=%d stack=%lu\n", who, what, vc.navigationController != nil,
           (unsigned long)vc.navigationController.viewControllers.count);
}

static NSString *itemTitle(UIBarButtonItem *item) {
    return item.title.length ? item.title : @"nil";
}

static NSString *itemAction(UIBarButtonItem *item) {
    return item.action ? NSStringFromSelector(item.action) : @"nil";
}

@implementation NavRootViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    Log("root", "viewDidLoad", self);
    self.navigationController.navigationBar.prefersLargeTitles = YES;
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;

    UIBarButtonItem *act = [[UIBarButtonItem alloc] initWithTitle:@"Act"
        style:UIBarButtonItemStylePlain target:self action:@selector(barAction:)];
    act.accessibilityIdentifier = @"nav.bar.act";
    UIBarButtonItem *off = [[UIBarButtonItem alloc] initWithTitle:@"Off"
        style:UIBarButtonItemStylePlain target:nil action:NULL];
    off.enabled = NO;
    NSMutableArray *right = [self.navigationItem.rightBarButtonItems mutableCopy] ?: [NSMutableArray array];
    [right addObject:off];
    [right addObject:act];
    self.navigationItem.rightBarButtonItems = right;

    self.restSlider = [[UISlider alloc] initWithFrame:CGRectMake(20, 420, 200, 31)];
    self.restSlider.minimumValue = 0.0;
    self.restSlider.maximumValue = 10.0;
    self.restSlider.value = 3.5;
    [self.view addSubview:self.restSlider];

    self.restStepper = [[UIStepper alloc] initWithFrame:CGRectMake(240, 420, 94, 32)];
    self.restStepper.minimumValue = 1.0;
    self.restStepper.maximumValue = 5.0;
    self.restStepper.stepValue = 1.0;
    self.restStepper.value = 2.0;
    [self.view addSubview:self.restStepper];

    self.restSegments = [[UISegmentedControl alloc] initWithItems:@[@"A", @"B", @"C"]];
    self.restSegments.frame = CGRectMake(20, 460, 240, 32);
    self.restSegments.selectedSegmentIndex = 1;
    [self.view addSubview:self.restSegments];

    self.restProgress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    self.restProgress.frame = CGRectMake(20, 504, 240, 4);
    self.restProgress.progress = 0.4;
    [self.view addSubview:self.restProgress];

    self.restPages = [[UIPageControl alloc] initWithFrame:CGRectMake(20, 520, 120, 30)];
    self.restPages.numberOfPages = 4;
    self.restPages.currentPage = 2;
    [self.view addSubview:self.restPages];

    self.restActivity = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.restActivity.frame = CGRectMake(160, 520, 30, 30);
    [self.restActivity startAnimating];
    [self.view addSubview:self.restActivity];

    self.restDate = [[UIDatePicker alloc] initWithFrame:CGRectMake(20, 570, 200, 32)];
    self.restDate.datePickerMode = UIDatePickerModeDate;
    [self.view addSubview:self.restDate];

    self.restSearch = [[UISearchBar alloc] initWithFrame:CGRectMake(20, 610, 300, 44)];
    self.restSearch.placeholder = @"Rest search";
    self.restSearch.text = @"query";
    [self.view addSubview:self.restSearch];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    printf("SB_EVENT root didAppear animated=%d title=%s\n", animated, self.navigationItem.title.UTF8String);
    static BOOL printed = NO;
    if (!printed) {
        printed = YES;
        [self.navigationController.view layoutIfNeeded];
        UINavigationBar *bar = self.navigationController.navigationBar;
        CGRect frame = bar.frame;
        CGRect bounds = bar.bounds;
        printf("SB_REST bar large=%d frame=%.3f,%.3f,%.3f,%.3f bounds=%.3f,%.3f,%.3f,%.3f largeMode=%ld\n",
               bar.prefersLargeTitles, frame.origin.x, frame.origin.y, frame.size.width, frame.size.height,
               bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height,
               (long)self.navigationItem.largeTitleDisplayMode);
        UIBarButtonItem *left = self.navigationItem.leftBarButtonItem;
        printf("SB_REST item side=left title=%s enabled=%d targetSelf=%d action=%s\n",
               itemTitle(left).UTF8String, left.enabled, left.target == self, itemAction(left).UTF8String);
        NSArray<UIBarButtonItem *> *right = self.navigationItem.rightBarButtonItems;
        for (NSUInteger index = 0; index < right.count; index++) {
            UIBarButtonItem *item = right[index];
            printf("SB_REST item side=right index=%lu title=%s enabled=%d targetSelf=%d action=%s\n",
                   (unsigned long)index, itemTitle(item).UTF8String, item.enabled,
                   item.target == self, itemAction(item).UTF8String);
        }
        printf("SB_REST controls slider=%.3f min=%.3f max=%.3f stepper=%.3f step=%.3f segs=%lu selected=%ld progress=%.3f page=%ld/%ld activity=%d\n",
               self.restSlider.value, self.restSlider.minimumValue, self.restSlider.maximumValue,
               self.restStepper.value, self.restStepper.stepValue,
               (unsigned long)self.restSegments.numberOfSegments, (long)self.restSegments.selectedSegmentIndex,
               self.restProgress.progress, (long)self.restPages.currentPage,
               (long)self.restPages.numberOfPages, self.restActivity.isAnimating);
        printf("SB_REST controls2 dateMode=%ld dateStyle=%ld searchPlaceholder=%s searchText=%s searchStyle=%ld\n",
               (long)self.restDate.datePickerMode, (long)self.restDate.preferredDatePickerStyle,
               self.restSearch.placeholder.UTF8String ?: "nil",
               self.restSearch.text.UTF8String ?: "nil",
               (long)self.restSearch.searchBarStyle);
        CGFloat largeTop = self.view.safeAreaInsets.top;
        self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
        [self.navigationController.view layoutIfNeeded];
        CGFloat inlineTop = self.view.safeAreaInsets.top;
        printf("SB_REST collapse largeTop=%.3f inlineTop=%.3f delta=%.3f\n",
               largeTop, inlineTop, largeTop - inlineTop);
        self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
        [self.navigationController.view layoutIfNeeded];
        printf("SB_REST collapse restoredTop=%.3f\n", self.view.safeAreaInsets.top);
    }
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    printf("SB_EVENT root didDisappear animated=%d\n", animated);
}
- (IBAction)go:(id)sender {
    printf("SB_EVENT root go\n");
    [self performSegueWithIdentifier:@"toDetail" sender:sender];
}
- (IBAction)barItems:(id)sender {
    printf("SB_EVENT root baritems\n");
    UIBarButtonItem *imageItem = [[UIBarButtonItem alloc]
        initWithImage:[[UIImage alloc] init] style:UIBarButtonItemStylePlain
        target:self action:@selector(barAction:)];
    UIBarButtonItem *customItem = [[UIBarButtonItem alloc]
        initWithCustomView:[[UISwitch alloc] initWithFrame:CGRectMake(0, 0, 51, 31)]];
    printf("SB_REST baritem image=%d imageTitle=%s imageEnabled=%d customView=%s customTitle=%s\n",
           imageItem.image != nil, imageItem.title.length ? imageItem.title.UTF8String : "nil",
           imageItem.enabled, customItem.customView ? object_getClassName(customItem.customView) : "none",
           customItem.title.length ? customItem.title.UTF8String : "nil");
}
- (IBAction)barAction:(id)sender {
    printf("SB_REST barAction title=%s\n", ((UIBarButtonItem *)sender).title.UTF8String ?: "nil");
}
- (IBAction)unwindToRoot:(UIStoryboardSegue *)segue {
    printf("SB_REST unwind id=%s source=%s dest=%s\n", segue.identifier.UTF8String,
           object_getClassName(segue.sourceViewController),
           object_getClassName(segue.destinationViewController));
}
- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier sender:(id)sender {
    printf("SB_EVENT root should id=%s\n", identifier.UTF8String);
    return YES;
}
- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
    printf("SB_EVENT root prepare id=%s dest=%s source=%s nav=%d\n", segue.identifier.UTF8String,
           object_getClassName(segue.destinationViewController), object_getClassName(segue.sourceViewController),
           self.navigationController != nil);
    if ([segue.destinationViewController isKindOfClass:[NavDetailViewController class]]) {
        ((NavDetailViewController *)segue.destinationViewController).message = @"from root";
    }
}
@end

@implementation NavDetailViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.detailLabel.text = [NSString stringWithFormat:@"Detail (%@)", self.message];
    Log("detail", "viewDidLoad", self);
    printf("SB_EVENT detail text=%s\n", self.detailLabel.text.UTF8String);
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    printf("SB_EVENT detail didAppear animated=%d stack=%lu\n", animated, (unsigned long)self.navigationController.viewControllers.count);
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    printf("SB_EVENT detail didDisappear animated=%d\n", animated);
}
- (IBAction)pop:(id)sender {
    printf("SB_EVENT detail pop\n");
    [self.navigationController popViewControllerAnimated:NO];
}
@end

@implementation NavModalViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    printf("SB_REST modal viewDidLoad presented=%d\n", self.isBeingPresented);
}
- (IBAction)close:(id)sender {
    printf("SB_REST modal close\n");
    [self dismissViewControllerAnimated:NO completion:nil];
}
@end

@interface NavEmbeddedViewController : UIViewController
@property(nonatomic, copy) NSString *message;
@end

@implementation NavEmbeddedViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    printf("SB_SEGUE embed child load prepared=%d parent=%d\n", self.message != nil,
           self.parentViewController != nil);
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    printf("SB_SEGUE embed child appear window=%d\n", self.view.window != nil);
}
@end

@interface NavSegueHostViewController : UIViewController
@property(nonatomic, weak) IBOutlet UIView *container;
@property(nonatomic, weak) IBOutlet UIButton *popoverButton;
@end

@implementation NavSegueHostViewController
- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier sender:(id)sender {
    printf("SB_SEGUE host should id=%s button=%d\n", identifier.UTF8String, sender == self.popoverButton);
    return YES;
}
- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
    UIViewController *destination = segue.destinationViewController;
    printf("SB_SEGUE host prepare id=%s dest=%s senderClass=%s\n", segue.identifier.UTF8String,
           object_getClassName(destination), sender ? object_getClassName(sender) : "nil");
    if ([segue.identifier isEqualToString:@"embedChild"]) {
        ((NavEmbeddedViewController *)destination).message = @"prepared";
    } else if ([segue.identifier isEqualToString:@"toPopover"]) {
        UIPopoverPresentationController *presentation = destination.popoverPresentationController;
        printf("SB_SEGUE popover prepare style=%ld controller=%d anchor=%d\n", (long)destination.modalPresentationStyle,
               presentation != nil, presentation.sourceView == self.popoverButton);
    }
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    UIViewController *child = self.childViewControllers.firstObject;
    CGRect frame = child.view.frame;
    printf("SB_SEGUE host child count=%lu parent=%d mounted=%d bounds=%.0f,%.0f\n",
           (unsigned long)self.childViewControllers.count, child.parentViewController == self,
           child.view.superview == self.container, frame.size.width, frame.size.height);
}
@end

@interface NavPopoverViewController : UIViewController
@end

@implementation NavPopoverViewController
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    printf("SB_SEGUE popover appear presenter=%d style=%ld window=%d\n",
           self.presentingViewController != nil, (long)self.modalPresentationStyle, self.view.window != nil);
}
- (IBAction)close:(id)sender {
    [self dismissViewControllerAnimated:NO completion:nil];
}
@end
