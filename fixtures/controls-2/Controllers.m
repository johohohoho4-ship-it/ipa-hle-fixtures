#import "Controllers.h"
#include <stdarg.h>
#include <stdio.h>

void F14Print(NSString *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    NSString *line = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    printf("%s\n", line.UTF8String);
    fflush(stdout);
}

@interface Controls2Controller () <UIPickerViewDataSource, UIPickerViewDelegate, UISearchBarDelegate, UISearchControllerDelegate, UISearchResultsUpdating>
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, strong) UIDatePicker *datePicker;
@property (nonatomic, strong) UIPickerView *picker;
@property (nonatomic, strong) UIPageControl *page;
@property (nonatomic, strong) UIProgressView *progress;
@property (nonatomic, strong) UIActivityIndicatorView *activity;
@property (nonatomic, strong) UISearchBar *search;
@property (nonatomic, strong) UISearchController *searchController;
@property (nonatomic) NSInteger pickerComponents;
@property (nonatomic) NSInteger pickerRows0;
@property (nonatomic) NSInteger pickerRows1;
@property (nonatomic) NSInteger pickerRows2;
@property (nonatomic) NSInteger pickerDidSelectCount;
@property (nonatomic) BOOL started;
@end

@implementation Controls2Controller

- (NSString *)formatUTCDate:(NSDate *)date {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"yyyy-MM-dd";
    formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    return [formatter stringFromDate:date];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Controls II";
    self.definesPresentationContext = YES;
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    self.pickerComponents = 2;
    self.pickerRows0 = 3;
    self.pickerRows1 = 2;
    self.pickerRows2 = 1;
    self.pickerDidSelectCount = 0;

    self.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
    self.searchController.searchResultsUpdater = self;
    self.searchController.delegate = self;
    self.searchController.obscuresBackgroundDuringPresentation = NO;
    self.searchController.hidesNavigationBarDuringPresentation = YES;
    self.searchController.automaticallyShowsCancelButton = YES;
    self.searchController.scopeBarActivation = UISearchControllerScopeBarActivationOnSearchActivation;
    self.searchController.searchBar.placeholder = @"Filter";
    self.searchController.searchBar.scopeButtonTitles = @[@"Any", @"Fav"];
    self.searchController.searchBar.delegate = self;
    self.searchController.searchBar.accessibilityIdentifier = @"f14.sc.search";
    self.searchController.searchBar.searchTextField.accessibilityIdentifier = @"f14.sc.field";
    self.navigationItem.searchController = self.searchController;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
    self.navigationItem.preferredSearchBarPlacement = UINavigationItemSearchBarPlacementStacked;

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 10;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.trailingAnchor constant:-20],
        [stack.topAnchor constraintEqualToAnchor:scroll.topAnchor constant:8],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.bottomAnchor constant:-20],
        [stack.widthAnchor constraintEqualToAnchor:scroll.widthAnchor constant:-40],
    ]];

    self.status = [[UILabel alloc] init];
    self.status.accessibilityIdentifier = @"f14.status";
    self.status.numberOfLines = 0;
    self.status.text = @"F14_READY";
    [stack addArrangedSubview:self.status];

    self.search = [[UISearchBar alloc] init];
    self.search.placeholder = @"Search";
    self.search.scopeButtonTitles = @[@"All", @"Open"];
    self.search.showsScopeBar = YES;
    self.search.showsCancelButton = YES;
    self.search.delegate = self;
    self.search.accessibilityIdentifier = @"f14.search";
    self.search.searchTextField.accessibilityIdentifier = @"f14.search.field";
    [stack addArrangedSubview:self.search];

    self.datePicker = [[UIDatePicker alloc] init];
    self.datePicker.datePickerMode = UIDatePickerModeDate;
    self.datePicker.date = [NSDate dateWithTimeIntervalSince1970:0];
    [self.datePicker addTarget:self action:@selector(dateChanged:)
              forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:self.datePicker];

    self.page = [[UIPageControl alloc] init];
    self.page.numberOfPages = 3;
    self.page.currentPage = 1;
    [self.page addTarget:self action:@selector(pageChanged:)
        forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:self.page];

    self.progress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    self.progress.progress = 0.4f;
    [stack addArrangedSubview:self.progress];

    self.activity = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    [self.activity startAnimating];
    [stack addArrangedSubview:self.activity];

    self.picker = [[UIPickerView alloc] init];
    self.picker.dataSource = self;
    self.picker.delegate = self;
    [stack addArrangedSubview:self.picker];
}

- (void)probeExtendedControls {
    // 1. UIDatePicker bounds, clamping, inverted bounds, minuteInterval, styles, countdown, UIControl
    NSDate *dMin = [NSDate dateWithTimeIntervalSince1970:1578614400];       // 2020-01-10
    NSDate *dMax = [NSDate dateWithTimeIntervalSince1970:1579478400];       // 2020-01-20
    NSDate *dAbove = [NSDate dateWithTimeIntervalSince1970:1580515200];     // 2020-02-01
    NSDate *dBelow = [NSDate dateWithTimeIntervalSince1970:1575158400];     // 2019-12-01
    NSDate *dMid = [NSDate dateWithTimeIntervalSince1970:1579046400];       // 2020-01-15
    NSDate *dShrinkMax = [NSDate dateWithTimeIntervalSince1970:1578787200]; // 2020-01-12
    NSDate *dInvMin = [NSDate dateWithTimeIntervalSince1970:1579910400];    // 2020-01-25
    NSDate *dInvDate = [NSDate dateWithTimeIntervalSince1970:1559347200];   // 2019-06-01
    NSDate *d2001 = [NSDate dateWithTimeIntervalSince1970:978307200];       // 2001-01-01

    self.datePicker.minimumDate = dMin;
    F14Print(@"F14_DP_MIN_CLAMP=%@", [self formatUTCDate:self.datePicker.date]);

    self.datePicker.maximumDate = dMax;
    [self.datePicker setDate:dAbove animated:NO];
    F14Print(@"F14_DP_MAX_CLAMP=%@", [self formatUTCDate:self.datePicker.date]);

    [self.datePicker setDate:dBelow animated:NO];
    F14Print(@"F14_DP_LOW_CLAMP=%@", [self formatUTCDate:self.datePicker.date]);

    [self.datePicker setDate:dMid animated:NO];
    F14Print(@"F14_DP_MID=%@", [self formatUTCDate:self.datePicker.date]);

    self.datePicker.maximumDate = dShrinkMax;
    F14Print(@"F14_DP_SHRINK_MAX=%@", [self formatUTCDate:self.datePicker.date]);

    self.datePicker.minimumDate = dInvMin; // min (2020-01-25) > max (2020-01-12) -> bounds ignored
    [self.datePicker setDate:dInvDate animated:NO];
    F14Print(@"F14_DP_INVERTED=%@", [self formatUTCDate:self.datePicker.date]);

    self.datePicker.minimumDate = nil;
    self.datePicker.maximumDate = nil;
    [self.datePicker setDate:d2001 animated:NO];
    F14Print(@"F14_DP_CLEARED=%@", [self formatUTCDate:self.datePicker.date]);

    self.datePicker.minuteInterval = 15;
    NSInteger validInt = self.datePicker.minuteInterval;
    self.datePicker.minuteInterval = 7;
    NSInteger invalidInt = self.datePicker.minuteInterval;
    self.datePicker.roundsToMinuteInterval = NO;
    F14Print(@"F14_DP_INTERVAL valid=%ld invalid=%ld rounds=%d",
             (long)validInt, (long)invalidInt, self.datePicker.roundsToMinuteInterval);

    self.datePicker.preferredDatePickerStyle = UIDatePickerStyleInline;
    NSInteger inlineStyle = self.datePicker.datePickerStyle;
    self.datePicker.preferredDatePickerStyle = UIDatePickerStyleAutomatic;
    self.datePicker.datePickerMode = UIDatePickerModeCountDownTimer;
    NSInteger countdownStyle = self.datePicker.datePickerStyle;
    F14Print(@"F14_DP_STYLE inline=%ld countdown=%ld", (long)inlineStyle, (long)countdownStyle);

    self.datePicker.countDownDuration = 1800.0;
    double cdMid = self.datePicker.countDownDuration;
    self.datePicker.countDownDuration = -10.0;
    double cdLow = self.datePicker.countDownDuration;
    self.datePicker.countDownDuration = 200000.0;
    double cdHigh = self.datePicker.countDownDuration;
    F14Print(@"F14_DP_COUNTDOWN mid=%.0f low=%.0f high=%.0f", cdMid, cdLow, cdHigh);

    NSArray<NSString *> *dpActions = [self.datePicker actionsForTarget:self
                                                       forControlEvent:UIControlEventValueChanged];
    F14Print(@"F14_DP_CONTROL events=%lu targets=%lu action=%@",
             (unsigned long)self.datePicker.allControlEvents,
             (unsigned long)self.datePicker.allTargets.count,
             dpActions.firstObject ?: @"none");

    // Restore baseline datePicker visual state.
    self.datePicker.datePickerMode = UIDatePickerModeDate;
    self.datePicker.preferredDatePickerStyle = UIDatePickerStyleCompact;
    self.datePicker.minuteInterval = 1;
    self.datePicker.roundsToMinuteInterval = YES;
    self.datePicker.date = [NSDate dateWithTimeIntervalSince1970:0];

    // 2. UIPickerView programmatic selection, reloadComponent:, reloadAllComponents, rowSizeForComponent:
    [self.picker selectRow:2 inComponent:0 animated:NO];
    F14Print(@"F14_PK_SELECT sel0=%ld didSelect=%ld",
             (long)[self.picker selectedRowInComponent:0], (long)self.pickerDidSelectCount);

    self.pickerRows0 = 2;
    [self.picker reloadComponent:0];
    F14Print(@"F14_PK_RELOAD0 rows=%ld,%ld sel=%ld,%ld",
             (long)[self.picker numberOfRowsInComponent:0],
             (long)[self.picker numberOfRowsInComponent:1],
             (long)[self.picker selectedRowInComponent:0],
             (long)[self.picker selectedRowInComponent:1]);

    self.pickerRows1 = 0;
    [self.picker reloadComponent:1];
    F14Print(@"F14_PK_RELOAD1 rows=%ld,%ld sel=%ld,%ld",
             (long)[self.picker numberOfRowsInComponent:0],
             (long)[self.picker numberOfRowsInComponent:1],
             (long)[self.picker selectedRowInComponent:0],
             (long)[self.picker selectedRowInComponent:1]);

    self.pickerComponents = 3;
    self.pickerRows0 = 4;
    self.pickerRows1 = 2;
    self.pickerRows2 = 1;
    [self.picker reloadAllComponents];
    F14Print(@"F14_PK_RELOAD_ALL comp=%ld rows=%ld,%ld,%ld sel=%ld,%ld,%ld didSelect=%ld",
             (long)self.picker.numberOfComponents,
             (long)[self.picker numberOfRowsInComponent:0],
             (long)[self.picker numberOfRowsInComponent:1],
             (long)[self.picker numberOfRowsInComponent:2],
             (long)[self.picker selectedRowInComponent:0],
             (long)[self.picker selectedRowInComponent:1],
             (long)[self.picker selectedRowInComponent:2],
             (long)self.pickerDidSelectCount);

    CGSize rs0 = [self.picker rowSizeForComponent:0];
    F14Print(@"F14_PK_ROWSIZE w=%.0f h=%.0f", rs0.width, rs0.height);

    // Restore 2 components (3, 2).
    self.pickerComponents = 2;
    self.pickerRows0 = 3;
    self.pickerRows1 = 2;
    [self.picker reloadAllComponents];
    [self.picker selectRow:0 inComponent:0 animated:NO];

    // 3. UIPageControl, UIProgressView, UIActivityIndicatorView extended properties
    self.page.currentPage = 99;
    NSInteger pcClamp = self.page.currentPage;
    self.page.numberOfPages = 2;
    NSInteger pcShrink = self.page.currentPage;
    self.page.numberOfPages = 1;
    self.page.hidesForSinglePage = YES;
    BOOL pcSingleHfs = self.page.hidesForSinglePage;
    BOOL pcHidden = self.page.isHidden;
    self.page.backgroundStyle = UIPageControlBackgroundStyleProminent;
    self.page.allowsContinuousInteraction = NO;
    self.page.direction = UIPageControlDirectionTopToBottom;
    F14Print(@"F14_PC_EXT clamp=%ld shrink=%ld singleHfs=%d hidden=%d bg=%ld cont=%d dir=%ld",
             (long)pcClamp, (long)pcShrink, pcSingleHfs, pcHidden,
             (long)self.page.backgroundStyle, self.page.allowsContinuousInteraction,
             (long)self.page.direction);
    self.page.numberOfPages = 3;
    self.page.currentPage = 1;
    self.page.hidesForSinglePage = NO;
    self.page.backgroundStyle = UIPageControlBackgroundStyleAutomatic;
    self.page.allowsContinuousInteraction = YES;
    self.page.direction = UIPageControlDirectionNatural;

    [self.progress setProgress:1.75f animated:NO];
    float pvHi = self.progress.progress;
    [self.progress setProgress:-0.25f animated:NO];
    float pvLo = self.progress.progress;
    self.progress.progressViewStyle = UIProgressViewStyleBar;
    NSInteger pvStyle = self.progress.progressViewStyle;
    NSProgress *obs = [NSProgress progressWithTotalUnitCount:10];
    obs.completedUnitCount = 3;
    self.progress.observedProgress = obs;
    float pvObs = self.progress.progress;
    F14Print(@"F14_PV_EXT hi=%.1f lo=%.1f style=%ld obs=%.1f", pvHi, pvLo, (long)pvStyle, pvObs);
    self.progress.observedProgress = nil;
    self.progress.progressViewStyle = UIProgressViewStyleDefault;
    self.progress.progress = 0.4f;

    [self.activity stopAnimating];
    BOOL aiStopped = self.activity.isAnimating;
    BOOL aiHidStopped = self.activity.isHidden;
    self.activity.hidesWhenStopped = NO;
    BOOL aiHidNoHide = self.activity.isHidden;
    self.activity.activityIndicatorViewStyle = UIActivityIndicatorViewStyleLarge;
    NSInteger aiStyle = self.activity.activityIndicatorViewStyle;
    [self.activity startAnimating];
    F14Print(@"F14_AI_EXT stopped=%d hidStopped=%d hidNoHide=%d style=%ld anim=%d",
             aiStopped, aiHidStopped, aiHidNoHide, (long)aiStyle, self.activity.isAnimating);
    self.activity.hidesWhenStopped = YES;
    self.activity.activityIndicatorViewStyle = UIActivityIndicatorViewStyleMedium;

    // 4. UISearchBar + UISearchController initial extended properties
    self.search.searchTextField.text = @"sync";
    NSString *tfSync = self.search.text ?: @"";
    self.search.text = nil;
    NSString *tfEmpty = self.search.searchTextField.text ?: @"";
    F14Print(@"F14_SB_EXT scopes=%@ idx=%ld showScope=%d showCancel=%d tfSync=%@ tfEmptyLen=%lu",
             [self.search.scopeButtonTitles componentsJoinedByString:@","],
             (long)self.search.selectedScopeButtonIndex,
             self.search.showsScopeBar,
             self.search.showsCancelButton,
             tfSync,
             (unsigned long)tfEmpty.length);

    F14Print(@"F14_SC_EXT active=%d navBound=%d hidesScroll=%d placement=%ld scopeAct=%ld scPlaceholder=%@",
             self.searchController.isActive,
             self.navigationItem.searchController == self.searchController,
             self.navigationItem.hidesSearchBarWhenScrolling,
             (long)self.navigationItem.preferredSearchBarPlacement,
             (long)self.searchController.scopeBarActivation,
             self.searchController.searchBar.placeholder ?: @"");
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.started) {
        return;
    }
    self.started = YES;
    F14Print(@"F14_START controls=6");
    F14Print(@"F14_DATE=%@", [self formatUTCDate:self.datePicker.date]);
    F14Print(@"F14_PICKER components=%ld rows=%ld,%ld selected=%ld,%ld",
             (long)self.picker.numberOfComponents,
             (long)[self.picker numberOfRowsInComponent:0],
             (long)[self.picker numberOfRowsInComponent:1],
             (long)[self.picker selectedRowInComponent:0],
             (long)[self.picker selectedRowInComponent:1]);
    F14Print(@"F14_PAGE pages=%ld current=%ld",
             (long)self.page.numberOfPages, (long)self.page.currentPage);
    F14Print(@"F14_PROGRESS=%.1f", self.progress.progress);
    F14Print(@"F14_ACTIVITY animating=%d", self.activity.isAnimating);
    F14Print(@"F14_SEARCH placeholder=%@", self.search.placeholder);
    F14Print(@"F14_DONE");
    [self probeExtendedControls];
}

- (void)dateChanged:(UIDatePicker *)picker {
    F14Print(@"F14_DATE_ACTION=%@", [self formatUTCDate:picker.date]);
}

- (void)pageChanged:(UIPageControl *)page {
    F14Print(@"F14_PAGE_ACTION=%ld", (long)page.currentPage);
}

#pragma mark - UISearchBarDelegate

- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar {
    if (searchBar == self.search) {
        F14Print(@"F14_SB_SHOULD_BEGIN=1");
    }
    return YES;
}

- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar {
    if (searchBar == self.search) {
        F14Print(@"F14_SB_DID_BEGIN");
    } else if (searchBar == self.searchController.searchBar) {
        F14Print(@"F14_SC_BAR_DID_BEGIN");
    }
}

- (BOOL)searchBarShouldEndEditing:(UISearchBar *)searchBar {
    if (searchBar == self.search) {
        F14Print(@"F14_SB_SHOULD_END=1");
    }
    return YES;
}

- (void)searchBarTextDidEndEditing:(UISearchBar *)searchBar {
    if (searchBar == self.search) {
        F14Print(@"F14_SB_DID_END");
    } else if (searchBar == self.searchController.searchBar) {
        F14Print(@"F14_SC_BAR_DID_END");
    }
}

- (BOOL)searchBar:(UISearchBar *)searchBar shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text {
    if (searchBar == self.search && [text isEqualToString:@"x"]) {
        F14Print(@"F14_SB_VETO=%@", text);
        return NO;
    }
    return YES;
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    if (searchBar == self.search) {
        self.status.text = [NSString stringWithFormat:@"SEARCH=%@", searchText];
        F14Print(@"F14_SEARCH_ACTION=%@", searchText);
    } else if (searchBar == self.searchController.searchBar) {
        F14Print(@"F14_SC_TEXT=%@", searchText);
    }
}

- (void)searchBar:(UISearchBar *)searchBar selectedScopeButtonIndexDidChange:(NSInteger)selectedScope {
    if (searchBar == self.search) {
        self.status.text = [NSString stringWithFormat:@"SCOPE=%ld", (long)selectedScope];
        F14Print(@"F14_SB_SCOPE=%ld", (long)selectedScope);
    } else if (searchBar == self.searchController.searchBar) {
        F14Print(@"F14_SC_SCOPE=%ld", (long)selectedScope);
    }
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    if (searchBar == self.search) {
        self.status.text = [NSString stringWithFormat:@"SB_SEARCH=%@", searchBar.text ?: @""];
        F14Print(@"F14_SB_SEARCH_CLICKED=%@", searchBar.text ?: @"");
    }
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    if (searchBar == self.search) {
        F14Print(@"F14_SB_CANCEL");
        searchBar.showsCancelButton = NO;
        [searchBar resignFirstResponder];
        self.status.text = @"SB_CANCELLED";
    } else if (searchBar == self.searchController.searchBar) {
        F14Print(@"F14_SC_CANCEL");
    }
}

#pragma mark - UISearchControllerDelegate & UISearchResultsUpdating

- (void)willPresentSearchController:(UISearchController *)searchController {
    F14Print(@"F14_SC_WILL_PRESENT active=%d", searchController.isActive);
}

- (void)didPresentSearchController:(UISearchController *)searchController {
    F14Print(@"F14_SC_DID_PRESENT active=%d cancel=%d scopeBar=%d",
             searchController.isActive,
             searchController.searchBar.showsCancelButton,
             searchController.searchBar.showsScopeBar);
    self.status.text = @"SC_ACTIVE";
}

- (void)willDismissSearchController:(UISearchController *)searchController {
    F14Print(@"F14_SC_WILL_DISMISS active=%d", searchController.isActive);
}

- (void)didDismissSearchController:(UISearchController *)searchController {
    F14Print(@"F14_SC_DID_DISMISS active=%d cancel=%d",
             searchController.isActive,
             searchController.searchBar.showsCancelButton);
    self.status.text = @"SC_DISMISSED";
}

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    NSString *text = searchController.searchBar.text ?: @"";
    NSInteger scope = searchController.searchBar.selectedScopeButtonIndex;
    F14Print(@"F14_SC_UPDATE active=%d text=%@ scope=%ld",
             searchController.isActive, text, (long)scope);
    if (searchController.isActive && (text.length > 0 || scope > 0)) {
        self.status.text = [NSString stringWithFormat:@"SC_UPD=%@ scope=%ld", text, (long)scope];
    }
}

#pragma mark - UIPickerViewDataSource & UIPickerViewDelegate

- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)pickerView {
    return self.pickerComponents;
}

- (NSInteger)pickerView:(UIPickerView *)pickerView numberOfRowsInComponent:(NSInteger)component {
    if (component == 0) {
        return self.pickerRows0;
    }
    if (component == 1) {
        return self.pickerRows1;
    }
    return self.pickerRows2;
}

- (CGFloat)pickerView:(UIPickerView *)pickerView widthForComponent:(NSInteger)component {
    return component == 0 ? 120.0 : 90.0;
}

- (CGFloat)pickerView:(UIPickerView *)pickerView rowHeightForComponent:(NSInteger)component {
    return 40.0;
}

- (NSString *)pickerView:(UIPickerView *)pickerView titleForRow:(NSInteger)row
            forComponent:(NSInteger)component {
    NSString *prefix = component == 0 ? @"A" : (component == 1 ? @"B" : @"C");
    return [NSString stringWithFormat:@"%@%ld", prefix, (long)row + 1];
}

- (void)pickerView:(UIPickerView *)pickerView didSelectRow:(NSInteger)row
       inComponent:(NSInteger)component {
    self.pickerDidSelectCount += 1;
    F14Print(@"F14_PICKER_ACTION component=%ld row=%ld", (long)component, (long)row);
}

@end
