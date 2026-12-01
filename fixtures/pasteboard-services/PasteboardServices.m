#import "PasteboardServices.h"
#import <UIKit/UIKit.h>
#include <stdio.h>

NSString *I11Measure(void) {
    UIPasteboard *board = [UIPasteboard generalPasteboard];
    NSInteger baseline = board.changeCount;
    board.string = @"Grüße aus der Probe";
    BOOL text = [board.string isEqualToString:@"Grüße aus der Probe"] && board.hasStrings;
    BOOL changed = board.changeCount > baseline;
    printf("I11_TEXT match=%d changed=%d\n", text, changed);

    static const unsigned char expected[] = {65, 66, 67};
    NSString *type = @"public.data";
    [board setData:[NSData dataWithBytes:expected length:sizeof(expected)] forPasteboardType:type];
    NSData *value = [board dataForPasteboardType:type];
    const unsigned char *bytes = value.bytes;
    BOOL data = value.length == sizeof(expected) && bytes[0] == expected[0] && bytes[1] == expected[1] && bytes[2] == expected[2];
    printf("I11_DATA match=%d\n", data);

    UIImpactFeedbackGenerator *impact = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [impact prepare];
    [impact impactOccurred];
    [[[UISelectionFeedbackGenerator alloc] init] selectionChanged];
    [[[UINotificationFeedbackGenerator alloc] init] notificationOccurred:UINotificationFeedbackTypeSuccess];
    puts("I11_FEEDBACK completed");

    UIDevice *device = [UIDevice currentDevice];
    device.batteryMonitoringEnabled = NO;
    printf("I11_DEVICE idiom=%ld battery=%.1f state=%ld monitoring=%d\n",
           (long)device.userInterfaceIdiom, device.batteryLevel, (long)device.batteryState,
           device.isBatteryMonitoringEnabled);
    return text && changed && data ? @"I11_DONE" : @"I11_FAIL";
}
