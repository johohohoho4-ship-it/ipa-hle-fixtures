#import "KeychainPersistence.h"
#import <Security/Security.h>
#include <stdio.h>

NSString *I6Measure(void) {
    static const unsigned char expected[] = {41, 42, 43};
    NSDictionary *ident = @{(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                            (__bridge id)kSecAttrService: @"org.ipahle.fixture.keychainpersistence.probe",
                            (__bridge id)kSecAttrAccount: @"synthetic-fixture-account"};
    NSMutableDictionary *query = [ident mutableCopy];
    query[(__bridge id)kSecReturnData] = @YES;
    CFTypeRef found = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &found);
    if (status == errSecItemNotFound) {
        NSMutableDictionary *item = [ident mutableCopy];
        item[(__bridge id)kSecValueData] = [NSData dataWithBytes:expected length:sizeof(expected)];
        OSStatus added = SecItemAdd((__bridge CFDictionaryRef)item, NULL);
        printf("I6_WRITE lookup=%d add=%d\n", (int)status, (int)added);
        return added == errSecSuccess ? @"I6_WRITE" : @"I6_FAIL";
    }

    NSData *value = CFBridgingRelease(found);
    const unsigned char *bytes = value.bytes;
    BOOL matched = status == errSecSuccess && value.length == sizeof(expected)
        && bytes[0] == expected[0] && bytes[1] == expected[1] && bytes[2] == expected[2];
    OSStatus deleted = matched ? SecItemDelete((__bridge CFDictionaryRef)ident) : status;
    printf("I6_READ lookup=%d match=%d delete=%d\n", (int)status, matched, (int)deleted);
    return matched && deleted == errSecSuccess ? @"I6_READ" : @"I6_FAIL";
}
