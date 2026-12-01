#import <UIKit/UIKit.h>

@interface BadgeView : UIView
@end

@interface CardOwner : NSObject
@property (weak, nonatomic) IBOutlet UILabel *captionLabel;
@end

@interface NavRootViewController : UIViewController
- (IBAction)go:(id)sender;
- (IBAction)barAction:(id)sender;
- (IBAction)barItems:(id)sender;
- (IBAction)unwindToRoot:(UIStoryboardSegue *)segue;
@end

@interface NavDetailViewController : UIViewController
@property (copy, nonatomic) NSString *message;
@property (weak, nonatomic) IBOutlet UILabel *detailLabel;
- (IBAction)pop:(id)sender;
@end

@interface NavModalViewController : UIViewController
- (IBAction)close:(id)sender;
@end

@interface NavCustomSegue : UIStoryboardSegue
@end
