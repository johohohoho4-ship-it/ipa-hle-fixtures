#import "NumberFormatterStyles.h"
#include <stdio.h>

static NSNumberFormatter *formatter(NSString *locale, NSNumberFormatterStyle style) {
    NSNumberFormatter *result = [[NSNumberFormatter alloc] init];
    result.locale = CFBridgingRelease(CFLocaleCreate(NULL, (__bridge CFStringRef)locale));
    result.numberStyle = style;
    return result;
}

static void format(NSString *locale, NSNumberFormatterStyle style, const char *profile, NSNumber *number) {
    NSString *formatted = [formatter(locale, style) stringFromNumber:number];
    printf("D7_NF_FORMAT %s=%s\n", profile, (formatted ?: @"<nil>").UTF8String);
}

void NFMeasure(void) {
    format(@"en_US", NSNumberFormatterCurrencyStyle, "usd", @(-1234.5));
    format(@"en_GB", NSNumberFormatterCurrencyStyle, "gbp", @1234.5);
    format(@"de_DE", NSNumberFormatterCurrencyStyle, "eur", @1234.5);
    format(@"en_US_POSIX", NSNumberFormatterCurrencyStyle, "usd_posix", @1234.5);
    format(@"en_US", NSNumberFormatterScientificStyle, "scientific_en", @1234.5);
    format(@"de_DE", NSNumberFormatterScientificStyle, "scientific_de", @0.0012345);
    format(@"en_US_POSIX", NSNumberFormatterScientificStyle, "scientific_posix", @1234.5);
    NSNumberFormatter *decimal = formatter(@"en_US", NSNumberFormatterDecimalStyle);
    NSNumber *invalid = [decimal numberFromString:@"12,34.5"];
    NSNumber *large = [decimal numberFromString:@"9,007,199,254,740,993"];
    printf("D7_NF_PARSE bad_group=%d large=%lld\n", invalid != nil, large.longLongValue);
    puts("D7_NF_DONE");
}
