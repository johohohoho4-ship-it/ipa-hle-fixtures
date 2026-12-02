#import "ViewController.h"

#include <stdio.h>

@interface ViewController () <UITextFieldDelegate, UITextViewDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextView *notesView;
@property (nonatomic, strong) UISwitch *enthusiasticSwitch;
@property (nonatomic, strong) UILabel *resultLabel;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    [self buildInterface];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (NSString *name in @[UIKeyboardWillShowNotification, UIKeyboardDidShowNotification,
                             UIKeyboardWillHideNotification, UIKeyboardDidHideNotification]) {
        [center addObserver:self selector:@selector(keyboardNotification:) name:name object:nil];
    }
    printf("F13_READY\n");
}

- (void)buildInterface {
    UIStackView *form = [[UIStackView alloc] init];
    form.axis = UILayoutConstraintAxisVertical;
    form.alignment = UIStackViewAlignmentFill;
    form.spacing = 18;
    form.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:form];

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [form.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:24],
        [form.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-24],
        [form.topAnchor constraintEqualToAnchor:safeArea.topAnchor constant:28],
        [form.bottomAnchor constraintLessThanOrEqualToAnchor:safeArea.bottomAnchor constant:-24]
    ]];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"UIKit-Formular";
    titleLabel.font = [UIFont systemFontOfSize:32 weight:UIFontWeightBold];
    titleLabel.textColor = UIColor.labelColor;
    titleLabel.numberOfLines = 0;
    [form addArrangedSubview:titleLabel];

    UILabel *hintLabel = [[UILabel alloc] init];
    hintLabel.text = @"Gib einen Namen ein und tippe auf den Button.";
    hintLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    hintLabel.textColor = UIColor.secondaryLabelColor;
    hintLabel.numberOfLines = 0;
    [form addArrangedSubview:hintLabel];

    self.nameField = [[UITextField alloc] init];
    self.nameField.accessibilityIdentifier = @"uikitForm.name";
    self.nameField.borderStyle = UITextBorderStyleRoundedRect;
    self.nameField.placeholder = @"Name";
    self.nameField.returnKeyType = UIReturnKeyDone;
    self.nameField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.nameField.autocapitalizationType = UITextAutocapitalizationTypeWords;
    self.nameField.delegate = self;
    self.nameField.clearButtonMode = UITextFieldViewModeWhileEditing;
    [self.nameField.heightAnchor constraintGreaterThanOrEqualToConstant:48].active = YES;
    [form addArrangedSubview:self.nameField];

    self.notesView = [[UITextView alloc] init];
    self.notesView.accessibilityIdentifier = @"uikitForm.notes";
    self.notesView.text = @"";
    self.notesView.delegate = self;
    self.notesView.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.notesView.layer.borderColor = UIColor.separatorColor.CGColor;
    self.notesView.layer.borderWidth = 1;
    self.notesView.layer.cornerRadius = 6;
    [self.notesView.heightAnchor constraintGreaterThanOrEqualToConstant:80].active = YES;
    [form addArrangedSubview:self.notesView];

    UILabel *switchLabel = [[UILabel alloc] init];
    switchLabel.text = @"Erweiterte Begrüßung";
    switchLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    switchLabel.textColor = UIColor.labelColor;

    self.enthusiasticSwitch = [[UISwitch alloc] init];
    self.enthusiasticSwitch.accessibilityIdentifier = @"uikitForm.enthusiastic";
    self.enthusiasticSwitch.on = NO;
    UIStackView *switchRow = [[UIStackView alloc] initWithArrangedSubviews:@[switchLabel, self.enthusiasticSwitch]];
    switchRow.axis = UILayoutConstraintAxisHorizontal;
    switchRow.alignment = UIStackViewAlignmentCenter;
    switchRow.distribution = UIStackViewDistributionEqualSpacing;
    [form addArrangedSubview:switchRow];

    UIButton *greetButton = [UIButton buttonWithType:UIButtonTypeSystem];
    greetButton.accessibilityIdentifier = @"uikitForm.submit";
    UIButtonConfiguration *buttonConfiguration = [UIButtonConfiguration filledButtonConfiguration];
    buttonConfiguration.title = @"Begrüßung anzeigen";
    buttonConfiguration.cornerStyle = UIButtonConfigurationCornerStyleMedium;
    greetButton.configuration = buttonConfiguration;
    [greetButton addTarget:self action:@selector(showGreeting) forControlEvents:UIControlEventTouchUpInside];
    [greetButton.heightAnchor constraintGreaterThanOrEqualToConstant:50].active = YES;
    [form addArrangedSubview:greetButton];

    self.resultLabel = [[UILabel alloc] init];
    self.resultLabel.accessibilityIdentifier = @"uikitForm.result";
    self.resultLabel.text = @"Noch nichts übernommen.";
    self.resultLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle3];
    self.resultLabel.textColor = UIColor.labelColor;
    self.resultLabel.numberOfLines = 0;
    [form addArrangedSubview:self.resultLabel];
}

- (void)showGreeting {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (name.length == 0) {
        name = @"Welt";
    }

    if (self.enthusiasticSwitch.isOn) {
        self.resultLabel.text = [NSString stringWithFormat:@"Hallo, %@! Schön, dass du da bist.", name];
    } else {
        self.resultLabel.text = [NSString stringWithFormat:@"Hallo, %@!", name];
    }
    [self.view endEditing:YES];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    printf("F13_TF_EVENT=shouldReturn first=%d\n", textField.isFirstResponder);
    [textField resignFirstResponder];
    return YES;
}

- (BOOL)textFieldShouldBeginEditing:(UITextField *)textField {
    printf("F13_TF_EVENT=shouldBegin\n");
    return YES;
}

- (void)textFieldDidBeginEditing:(UITextField *)textField {
    printf("F13_TF_EVENT=didBegin first=%d\n", textField.isFirstResponder);
}

- (BOOL)textFieldShouldEndEditing:(UITextField *)textField {
    printf("F13_TF_EVENT=shouldEnd\n");
    return YES;
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
    printf("F13_TF_EVENT=didEnd first=%d text=%s\n", textField.isFirstResponder,
           textField.text.UTF8String ?: "nil");
}

- (BOOL)textFieldShouldClear:(UITextField *)textField {
    printf("F13_TF_EVENT=shouldClear\n");
    return YES;
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    printf("F13_TF_EVENT=change loc=%lu len=%lu text=%s\n", (unsigned long)range.location,
           (unsigned long)range.length, string.UTF8String ?: "nil");
    return YES;
}

- (BOOL)textViewShouldBeginEditing:(UITextView *)textView {
    printf("F13_TV_EVENT=shouldBegin\n");
    return YES;
}

- (void)textViewDidBeginEditing:(UITextView *)textView {
    printf("F13_TV_EVENT=didBegin first=%d\n", textView.isFirstResponder);
}

- (BOOL)textViewShouldEndEditing:(UITextView *)textView {
    printf("F13_TV_EVENT=shouldEnd\n");
    return YES;
}

- (void)textViewDidEndEditing:(UITextView *)textView {
    printf("F13_TV_EVENT=didEnd first=%d text=%s\n", textView.isFirstResponder,
           textView.text.UTF8String ?: "nil");
}

- (BOOL)textView:(UITextView *)textView shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text {
    printf("F13_TV_EVENT=change loc=%lu len=%lu text=%s\n", (unsigned long)range.location,
           (unsigned long)range.length, text.UTF8String ?: "nil");
    if ([text isEqualToString:@"\n"]) {
        [textView resignFirstResponder];
        return NO;
    }
    return YES;
}

- (void)keyboardNotification:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    printf("F13_KB name=%s frame=%.2f,%.2f,%.2f,%.2f duration=%.3f first=%d/%d\n",
           note.name.UTF8String, frame.origin.x, frame.origin.y, frame.size.width, frame.size.height,
           duration, self.nameField.isFirstResponder, self.notesView.isFirstResponder);
}

@end