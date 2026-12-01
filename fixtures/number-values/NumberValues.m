#import "NumberValues.h"

#import <UIKit/UIKit.h>
#include <stdio.h>
#include <string.h>

// D6: deterministic values of NSNumber, NSDecimalNumber, NSValue, NSMutableData and NSUUID.
// Every line starts with NV_ and holds no address and no random value: a random NSUUID is
// reported by its shape only. NV_DONE ends the protocol.

static const char *nv_str(NSString *string) {
    return string ? string.UTF8String : "(nil)";
}

static void nv_hex(const char *name, NSData *data) {
    const unsigned char *bytes = data.bytes;
    printf("NV_DATA %s length=%lu hex=", name, (unsigned long)data.length);
    for (NSUInteger i = 0; i < data.length; i++) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
}

static void nv_numbers(void) {
    NSArray<NSNumber *> *numbers = @[@42, @(-7), @3.25, @YES, [NSNumber numberWithFloat:1.5f],
                                     [NSNumber numberWithUnsignedInt:7u], [NSNumber numberWithLongLong:-9000000000LL],
                                     [NSNumber numberWithUnsignedLongLong:18446744073709551615ULL],
                                     [NSNumber numberWithShort:-12], [NSNumber numberWithChar:65]];
    NSUInteger index = 0;
    for (NSNumber *number in numbers) {
        printf("NV_NUMBER index=%lu type=%s string=%s int=%d long=%lld double=%.6f bool=%d\n",
               (unsigned long)index++, number.objCType, nv_str(number.stringValue), number.intValue,
               number.longLongValue, number.doubleValue, number.boolValue);
    }
    printf("NV_NUMBER compare=%ld,%ld,%ld equal=%d\n", (long)[@5 compare:@7], (long)[@7 compare:@7],
           (long)[@9 compare:@7], [@2 isEqualToNumber:@2.0]);
}

static void nv_decimals(void) {
    NSDecimalNumber *a = [NSDecimalNumber decimalNumberWithString:@"12.345"];
    NSDecimalNumber *b = [NSDecimalNumber decimalNumberWithString:@"0.655"];
    printf("NV_DECIMAL a=%s b=%s sum=%s difference=%s product=%s quotient=%s\n", nv_str(a.stringValue),
           nv_str(b.stringValue), nv_str([a decimalNumberByAdding:b].stringValue),
           nv_str([a decimalNumberBySubtracting:b].stringValue), nv_str([a decimalNumberByMultiplyingBy:b].stringValue),
           nv_str([[NSDecimalNumber decimalNumberWithString:@"1"] decimalNumberByDividingBy:
                   [NSDecimalNumber decimalNumberWithString:@"8"]].stringValue));
    printf("NV_DECIMAL double=%.6f compare=%ld zero=%s one=%s nan=%d\n", a.doubleValue, (long)[a compare:b],
           nv_str(NSDecimalNumber.zero.stringValue), nv_str(NSDecimalNumber.one.stringValue),
           [[NSDecimalNumber decimalNumberWithString:@"x"] isEqualToNumber:NSDecimalNumber.notANumber]);
}

static void nv_values(void) {
    NSValue *point = [NSValue valueWithCGPoint:CGPointMake(1.5, -2.0)];
    NSValue *size = [NSValue valueWithCGSize:CGSizeMake(320.0, 44.0)];
    NSValue *rect = [NSValue valueWithCGRect:CGRectMake(1.0, 2.0, 3.0, 4.0)];
    NSValue *range = [NSValue valueWithRange:NSMakeRange(3, 9)];
    CGPoint p = point.CGPointValue;
    CGSize s = size.CGSizeValue;
    CGRect r = rect.CGRectValue;
    NSRange g = range.rangeValue;
    printf("NV_VALUE point=%.3f,%.3f size=%.3f,%.3f rect=%.3f,%.3f,%.3f,%.3f range=%lu,%lu\n", p.x, p.y,
           s.width, s.height, r.origin.x, r.origin.y, r.size.width, r.size.height,
           (unsigned long)g.location, (unsigned long)g.length);
    printf("NV_VALUE equal=%d,%d\n", [point isEqualToValue:[NSValue valueWithCGPoint:CGPointMake(1.5, -2.0)]],
           [point isEqualToValue:[NSValue valueWithCGPoint:CGPointMake(1.5, 2.0)]]);
}

static void nv_data(void) {
    NSMutableData *data = [NSMutableData dataWithBytes:"abc" length:3];
    nv_hex("start", data);
    [data appendBytes:"def" length:3];
    nv_hex("appendBytes", data);
    [data appendData:[NSData dataWithBytes:"\x01\x02" length:2]];
    nv_hex("appendData", data);
    [data replaceBytesInRange:NSMakeRange(1, 2) withBytes:"XY"];
    nv_hex("replace", data);
    [data replaceBytesInRange:NSMakeRange(0, 1) withBytes:"1234" length:4];
    nv_hex("replaceLonger", data);
    [data replaceBytesInRange:NSMakeRange(2, 5) withBytes:"z" length:1];
    nv_hex("replaceShorter", data);
    [data setLength:8];
    nv_hex("setLengthGrow", data);
    [data setLength:3];
    nv_hex("setLengthShrink", data);
    [data increaseLengthBy:2];
    nv_hex("increaseLength", data);
    printf("NV_DATA equal=%d base64=%s\n", [data isEqualToData:[NSData dataWithBytes:"12z\0\0" length:5]],
           nv_str([data base64EncodedStringWithOptions:0]));
}

static void nv_uuids(void) {
    NSUUID *fixed = [[NSUUID alloc] initWithUUIDString:@"E621E1F8-C36C-495A-93FC-0C247A3E6E5F"];
    NSUUID *lower = [[NSUUID alloc] initWithUUIDString:@"e621e1f8-c36c-495a-93fc-0c247a3e6e5f"];
    NSUUID *invalid = [[NSUUID alloc] initWithUUIDString:@"not-a-uuid"];
    uuid_t bytes;
    [fixed getUUIDBytes:bytes];
    printf("NV_UUID fixed=%s lower=%s invalid=%d equal=%d bytes=", nv_str(fixed.UUIDString), nv_str(lower.UUIDString),
           invalid == nil, [fixed isEqual:lower]);
    for (int i = 0; i < 16; i++) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    NSUUID *first = [NSUUID UUID];
    NSUUID *second = [NSUUID UUID];
    NSString *text = first.UUIDString;
    printf("NV_UUID random length=%lu version=%c variant=%d hyphens=%d,%d,%d,%d differ=%d\n", (unsigned long)text.length,
           [text characterAtIndex:14], strchr("89AB", [text characterAtIndex:19]) != NULL,
           [text characterAtIndex:8] == '-', [text characterAtIndex:13] == '-', [text characterAtIndex:18] == '-',
           [text characterAtIndex:23] == '-', ![first isEqual:second]);
}

void NVMeasure(void) {
    nv_numbers();
    nv_decimals();
    nv_values();
    nv_data();
    nv_uuids();
    printf("NV_DONE\n");
}
