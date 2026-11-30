#import "NumberHash.h"

#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>

// CoreFoundation's CFNumber hash (CFNumber.c __CFNumberHash, ForFoundationOnly.h):
//   SInt8/16/32 -> _CFHashInt(i) = |i| * 2654435761
//   everything else (SInt64, Float32/64) -> _CFHashDouble((double)value)
// _CFHashDouble rounds to the nearest integer and mixes the fraction with ULONG_MAX.
// The app prints both the native hash and the formula's expected value, so the
// native run confirms the source formula and the strict HLE shows deviations.

#define HASHFACTOR 2654435761ULL

static uint64_t nh_int_formula(int64_t value) {
    uint64_t magnitude = value > 0 ? (uint64_t)value : (uint64_t)(-(value + 1)) + 1;
    return magnitude * HASHFACTOR;
}

static uint64_t nh_double_formula(double value) {
    double d = value < 0 ? -value : value;
    double integral = floor(d + 0.5);
    double ulong_max = (double)ULONG_MAX;
    uint64_t integral_hash = (uint64_t)(HASHFACTOR * (uint64_t)fmod(integral, ulong_max));
    return integral_hash + (uint64_t)((d - integral) * ulong_max);
}

static uint64_t nh_expected(NSNumber *number, const char **formula) {
    if (CFGetTypeID((CFTypeRef)number) == CFBooleanGetTypeID()) {
        *formula = "int";
        return nh_int_formula(number.boolValue ? 1 : 0);
    }
    CFNumberType type = CFNumberGetType((CFNumberRef)number);
    if (type == kCFNumberSInt8Type || type == kCFNumberSInt16Type || type == kCFNumberSInt32Type) {
        int32_t value = 0;
        CFNumberGetValue((CFNumberRef)number, kCFNumberSInt32Type, &value);
        *formula = "int";
        return nh_int_formula(value);
    }
    if (type == kCFNumberFloat32Type) {
        float value = 0;
        CFNumberGetValue((CFNumberRef)number, kCFNumberFloat32Type, &value);
        *formula = "double";
        return nh_double_formula((double)value);
    }
    if (type == kCFNumberFloat64Type) {
        double value = 0;
        CFNumberGetValue((CFNumberRef)number, kCFNumberFloat64Type, &value);
        *formula = "double";
        return nh_double_formula(value);
    }
    int64_t value = 0;
    CFNumberGetValue((CFNumberRef)number, kCFNumberSInt64Type, &value);
    *formula = "double";
    return nh_double_formula((double)value);
}

static void nh_case(const char *name, NSNumber *number) {
    const char *formula = "?";
    uint64_t expected = nh_expected(number, &formula);
    uint64_t value_hash = (uint64_t)number.hash;
    uint64_t cf_hash = (uint64_t)CFHash((CFTypeRef)number);
    CFNumberType type = CFGetTypeID((CFTypeRef)number) == CFBooleanGetTypeID()
        ? (CFNumberType)0 : CFNumberGetType((CFNumberRef)number);
    printf("NH_CASE name=%s type=%d formula=%s hash=%llu cfhash=%llu expected=%llu match=%d\n",
           name, (int)type, formula,
           (unsigned long long)value_hash, (unsigned long long)cf_hash,
           (unsigned long long)expected, value_hash == expected ? 1 : 0);
}

static void nh_pair(const char *name, NSNumber *left, NSNumber *right) {
    uint64_t left_hash = (uint64_t)left.hash;
    uint64_t right_hash = (uint64_t)right.hash;
    printf("NH_PAIR name=%s equal=%d hash_a=%llu hash_b=%llu hash_equal=%d\n",
           name, left.isEqualToNumber(right) ? 1 : 0,
           (unsigned long long)left_hash, (unsigned long long)right_hash,
           left_hash == right_hash ? 1 : 0);
}

void NHMeasure(void) {
    NSNumber *int32_value = [NSNumber numberWithInt:42];
    NSNumber *int32_negative = [NSNumber numberWithInt:-42];
    NSNumber *int64_value = [NSNumber numberWithLongLong:42LL];
    NSNumber *double_value = [NSNumber numberWithDouble:2.5];
    NSNumber *double_negative = [NSNumber numberWithDouble:-2.5];
    NSNumber *double_half = [NSNumber numberWithDouble:0.5];
    NSNumber *bool_yes = [NSNumber numberWithBool:YES];
    NSNumber *bool_no = [NSNumber numberWithBool:NO];
    NSNumber *large = [NSNumber numberWithLongLong:9007199254740993LL];
    NSNumber *int64_max = [NSNumber numberWithLongLong:INT64_MAX];
    NSNumber *uint64_max = [NSNumber numberWithUnsignedLongLong:UINT64_MAX];
    NSNumber *uint32_max = [NSNumber numberWithUnsignedInt:4294967295U];
    NSNumber *char_value = [NSNumber numberWithChar:7];
    NSNumber *float_value = [NSNumber numberWithFloat:1.5f];

    nh_case("int32", int32_value);
    nh_case("int32_negative", int32_negative);
    nh_case("int64", int64_value);
    nh_case("double", double_value);
    nh_case("double_negative", double_negative);
    nh_case("double_half", double_half);
    nh_case("bool_yes", bool_yes);
    nh_case("bool_no", bool_no);
    nh_case("large_2p53p1", large);
    nh_case("int64_max", int64_max);
    nh_case("uint64_max", uint64_max);
    nh_case("uint32_max", uint32_max);
    nh_case("char", char_value);
    nh_case("float", float_value);

    nh_pair("int32_vs_int64", int32_value, int64_value);
    nh_pair("int_vs_double42", int32_value, [NSNumber numberWithDouble:42.0]);
    nh_pair("bool_vs_int1", bool_yes, [NSNumber numberWithInt:1]);
    nh_pair("large_vs_double", large, [NSNumber numberWithDouble:9007199254740992.0]);
    nh_pair("uint64max_vs_neg1", uint64_max, [NSNumber numberWithInt:-1]);
    nh_pair("neg_vs_double", int32_negative, [NSNumber numberWithDouble:-42.0]);

    printf("NH_DONE\n");
    fflush(stdout);
}
