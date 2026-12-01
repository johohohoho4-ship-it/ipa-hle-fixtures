#import "ViewControllers.h"
#include <stdio.h>

// F5 reference: the classes a real ibtool storyboard stores beyond UIView/UILabel/UIButton/UIImageView: a stack view
// with arranged labels, a text field, a switch, a tap gesture recognizer, an outlet collection and a control action.
// Every line starts with SBCTL; the HLE replays the same compiled storyboard and must print the same lines.

static NSString *Frame(CGRect r) { return [NSString stringWithFormat:@"%g,%g,%g,%g", r.origin.x, r.origin.y, r.size.width, r.size.height]; }

@implementation SBControlsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    // Die Bezeichner stehen bewusst im Code, nicht im Storyboard: der Nib-Lader soll die
    // Kontrollklassen selbst liefern, und der XCUITest braucht nur stabile Namen.
    self.stackView.accessibilityIdentifier = @"sbctl.stack";
    self.nameField.accessibilityIdentifier = @"sbctl.field";
    self.toggle.accessibilityIdentifier = @"sbctl.switch";
    self.tapView.accessibilityIdentifier = @"sbctl.tap";
    // Der Doppeltipp hängt bewusst im Code: ein Gestenerkenner im Storyboard hat keinen
    // prüfbaren ibtool-Beleg, die Messung soll aber denselben Ablauf (zwei Taps -> Action) zeigen.
    UITapGestureRecognizer *doubleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)];
    doubleTap.numberOfTapsRequired = 2;
    [self.tapView addGestureRecognizer:doubleTap];
    printf("SBCTL load outlets stack=%d field=%d toggle=%d tap=%d labels=%lu\n", self.stackView != nil, self.nameField != nil,
           self.toggle != nil, self.tapView != nil, (unsigned long)self.labels.count);
    printf("SBCTL stack axis=%ld spacing=%g distribution=%ld alignment=%ld arranged=%lu subviews=%lu\n", (long)self.stackView.axis,
           self.stackView.spacing, (long)self.stackView.distribution, (long)self.stackView.alignment,
           (unsigned long)self.stackView.arrangedSubviews.count, (unsigned long)self.stackView.subviews.count);
    for (UILabel *label in self.labels)
        printf("SBCTL collection label text=%s tag=%ld inStack=%d\n", label.text.UTF8String, (long)label.tag,
               [self.stackView.arrangedSubviews containsObject:label]);
    printf("SBCTL field text=%s placeholder=%s border=%ld font=%g\n", self.nameField.text ? self.nameField.text.UTF8String : "(nil)",
           self.nameField.placeholder.UTF8String, (long)self.nameField.borderStyle, self.nameField.font.pointSize);
    printf("SBCTL switch on=%d\n", self.toggle.on);
    UIGestureRecognizer *gesture = self.tapView.gestureRecognizers.firstObject;
    printf("SBCTL gesture count=%lu class=%s taps=%ld touches=%ld\n", (unsigned long)self.tapView.gestureRecognizers.count,
           gesture ? NSStringFromClass([gesture class]).UTF8String : "(none)",
           (long)([gesture isKindOfClass:[UITapGestureRecognizer class]] ? ((UITapGestureRecognizer *)gesture).numberOfTapsRequired : -1),
           (long)([gesture isKindOfClass:[UITapGestureRecognizer class]] ? ((UITapGestureRecognizer *)gesture).numberOfTouchesRequired : -1));
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    printf("SBCTL frame stack=%s field=%s toggle=%s tap=%s\n", Frame(self.stackView.frame).UTF8String,
           Frame(self.nameField.frame).UTF8String, Frame(self.toggle.frame).UTF8String, Frame(self.tapView.frame).UTF8String);
    for (UILabel *label in self.labels) printf("SBCTL label %s frame=%s\n", label.text.UTF8String, Frame(label.frame).UTF8String);

    UINib *splitNib = [UINib nibWithNibName:@"ControlsSplit" bundle:[NSBundle mainBundle]];
    UIView *splitView = [[splitNib instantiateWithOwner:self options:nil] firstObject];
    splitView.frame = CGRectMake(20, 400, 350, 220);
    [self.view addSubview:splitView];
    printf("SBCTL split outlets stack=%d field=%d toggle=%d labels=%lu\n", self.splitStack != nil,
           self.splitField != nil, self.splitSwitch != nil, (unsigned long)self.splitLabels.count);
    printf("SBCTL split stack axis=%ld spacing=%g distribution=%ld alignment=%ld arranged=%lu\n",
           (long)self.splitStack.axis, self.splitStack.spacing, (long)self.splitStack.distribution,
           (long)self.splitStack.alignment, (unsigned long)self.splitStack.arrangedSubviews.count);
    printf("SBCTL split field text=%s placeholder=%s border=%ld\n",
           self.splitField.text ? self.splitField.text.UTF8String : "(nil)",
           self.splitField.placeholder ? self.splitField.placeholder.UTF8String : "(nil)",
           (long)self.splitField.borderStyle);
    printf("SBCTL split switch on=%d\n", self.splitSwitch.on);
    for (UILabel *label in self.splitLabels) {
        printf("SBCTL split label text=%s tag=%ld\n", label.text.UTF8String, (long)label.tag);
    }
}

- (void)tapped:(UITapGestureRecognizer *)sender {
    printf("SBCTL tapped state=%ld\n", (long)sender.state);
}

- (void)toggled:(UISwitch *)sender {
    printf("SBCTL toggled on=%d\n", sender.on);
}

@end
