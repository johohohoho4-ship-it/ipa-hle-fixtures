#import <UIKit/UIKit.h>

void TBPrint(NSString *format, ...);
extern BOOL TBLogDisappear;

@protocol TabHostActions <NSObject>
- (void)replaceControllers:(UIButton *)sender;
- (void)switchInAppear:(UIButton *)sender;
- (void)updateLabels;
@end

@interface TabController : UIViewController
@property (nonatomic, copy) NSString *name;
@property (nonatomic, weak) UILabel *statusLabel;
@property (nonatomic, weak) id<TabHostActions> host;
@end

@interface TabHostController : UITabBarController
@property (nonatomic) BOOL switchInViewDidAppear;
@property (nonatomic) BOOL logHostAppearance;
@property (nonatomic, weak) id<TabHostActions> host;
@end
