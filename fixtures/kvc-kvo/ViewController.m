#import "ViewController.h"

#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static int kCtx1;
static int kCtx2;
static int kCtx3;

static int sChecks;
static int sFailures;

static void emit_text(const char *text) {
    size_t remaining = strlen(text);
    const char *cursor = text;
    while (remaining > 0) {
        ssize_t written = write(STDOUT_FILENO, cursor, remaining);
        if (written <= 0) {
            break;
        }
        cursor += written;
        remaining -= (size_t)written;
    }
    (void)write(STDOUT_FILENO, "\n", 1);
}

static void emit_string(NSString *text) {
    const char *bytes = text.UTF8String;
    emit_text(bytes != NULL ? bytes : "(null)");
}

static void expect_line(NSString *actual, NSString *expected) {
    sChecks += 1;
    emit_string(actual);
    if (![actual isEqualToString:expected]) {
        sFailures += 1;
        emit_string([NSString stringWithFormat:@"KVO_MISMATCH expected=%@", expected]);
    }
}

static NSString *format_value(id value) {
    if (value == nil) {
        return @"-";
    }
    if ([value isEqual:[NSNull null]]) {
        return @"<null>";
    }
    if ([value isKindOfClass:[NSString class]]) {
        return (NSString *)value;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value stringValue];
    }
    return @"<obj>";
}

static int context_tag(void *context) {
    if (context == &kCtx1) {
        return 1;
    }
    if (context == &kCtx2) {
        return 2;
    }
    if (context == &kCtx3) {
        return 3;
    }
    return 0;
}

@interface KVONode : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) NSInteger age;
@property (nonatomic, assign) double score;
@property (nonatomic, strong) KVONode *child;
@property (nonatomic, strong) KVONode *alt;
@property (nonatomic, assign) NSInteger manualValue;
@end

@implementation KVONode
+ (BOOL)automaticallyNotifiesObserversForKey:(NSString *)key {
    if ([key isEqualToString:@"manualValue"]) {
        return NO;
    }
    return [super automaticallyNotifiesObserversForKey:key];
}

- (void)setManualValue:(NSInteger)manualValue {
    [self willChangeValueForKey:@"manualValue"];
    _manualValue = manualValue;
    [self didChangeValueForKey:@"manualValue"];
}
@end

@interface KVCIvarDenyBase : NSObject {
    NSInteger _secret;
}
- (NSInteger)peekSecret;
@end

@implementation KVCIvarDenyBase
- (instancetype)init {
    self = [super init];
    if (self) {
        _secret = 7;
    }
    return self;
}

+ (BOOL)accessInstanceVariablesDirectly {
    return self == [KVCIvarDenyBase class];
}

- (NSInteger)peekSecret {
    return _secret;
}
@end

@interface KVCIvarDenySub : KVCIvarDenyBase
@end

@implementation KVCIvarDenySub
@end

@class KVCIvarAllowSub;

@interface KVCIvarAllowBase : NSObject {
    NSInteger _secret;
}
- (NSInteger)peekSecret;
@end

@interface KVCIvarAllowSub : KVCIvarAllowBase
@end

@implementation KVCIvarAllowBase
- (instancetype)init {
    self = [super init];
    if (self) {
        _secret = 7;
    }
    return self;
}

+ (BOOL)accessInstanceVariablesDirectly {
    return self == [KVCIvarAllowSub class];
}

- (NSInteger)peekSecret {
    return _secret;
}
@end

@implementation KVCIvarAllowSub
@end

@interface KVORecorder : NSObject
@property (nonatomic, weak) id expectedObject;
@property (nonatomic, strong) NSMutableArray<NSString *> *records;
@end

@implementation KVORecorder
- (instancetype)init {
    self = [super init];
    if (self) {
        _records = [NSMutableArray array];
    }
    return self;
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *)context {
    BOOL prior = [change[NSKeyValueChangeNotificationIsPriorKey] boolValue];
    NSString *line = [NSString stringWithFormat:@"kp=%@ same=%d ctx=%d prior=%d old=%@ new=%@",
                      keyPath,
                      (object == self.expectedObject) ? 1 : 0,
                      context_tag(context),
                      prior ? 1 : 0,
                      format_value(change[NSKeyValueChangeOldKey]),
                      format_value(change[NSKeyValueChangeNewKey])];
    [self.records addObject:line];
}
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UILayoutConstraintAlignmentCenter;
    content.spacing = 24;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:content];

    UILabel *title = [[UILabel alloc] init];
    title.accessibilityIdentifier = @"kvo.title";
    title.text = @"D3 KVC / KVO Fixture";
    title.font = [UIFont systemFontOfSize:24 weight:UIFontWeightBold];
    [content addArrangedSubview:title];

    UILabel *status = [[UILabel alloc] init];
    status.accessibilityIdentifier = @"kvo.status";
    status.text = @"D3-Prüfung läuft …";
    status.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    [content addArrangedSubview:status];

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintGreaterThanOrEqualToAnchor:safeArea.leadingAnchor constant:20],
        [content.trailingAnchor constraintLessThanOrEqualToAnchor:safeArea.trailingAnchor constant:-20],
        [content.centerYAnchor constraintEqualToAnchor:safeArea.centerYAnchor]
    ]];

    [self runChecksWithStatusLabel:status];
}

- (void)runChecksWithStatusLabel:(UILabel *)statusLabel {
    NSKeyValueObservingOptions allOptions =
        NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld |
        NSKeyValueObservingOptionInitial | NSKeyValueObservingOptionPrior;
    NSKeyValueObservingOptions oldNew =
        NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld;

    // 1. Nested 2-level key-path observation (child.name) with initial, prior, setter, setValue:forKeyPath:, rebind, nil.
    KVONode *root = [KVONode new];
    KVONode *child1 = [KVONode new];
    child1.name = @"Alice";
    KVONode *child2 = [KVONode new];
    child2.name = @"Bob";

    KVORecorder *rec = [KVORecorder new];
    rec.expectedObject = root;
    [root addObserver:rec forKeyPath:@"child.name" options:allOptions context:&kCtx1];
    root.child = child1;
    child1.name = @"Cara";
    [root setValue:@"Dan" forKeyPath:@"child.name"];
    root.child = child2;
    child1.name = @"Ignored";
    child2.name = @"Eve";
    root.child = nil;
    child2.name = @"Gone";
    [root removeObserver:rec forKeyPath:@"child.name" context:&kCtx1];

    NSArray<NSString *> *expectedNested = @[
        @"kp=child.name same=1 ctx=1 prior=0 old=- new=<null>",
        @"kp=child.name same=1 ctx=1 prior=1 old=<null> new=-",
        @"kp=child.name same=1 ctx=1 prior=0 old=<null> new=Alice",
        @"kp=child.name same=1 ctx=1 prior=1 old=Alice new=-",
        @"kp=child.name same=1 ctx=1 prior=0 old=Alice new=Cara",
        @"kp=child.name same=1 ctx=1 prior=1 old=Cara new=-",
        @"kp=child.name same=1 ctx=1 prior=0 old=Cara new=Dan",
        @"kp=child.name same=1 ctx=1 prior=1 old=Dan new=-",
        @"kp=child.name same=1 ctx=1 prior=0 old=Dan new=Bob",
        @"kp=child.name same=1 ctx=1 prior=1 old=Bob new=-",
        @"kp=child.name same=1 ctx=1 prior=0 old=Bob new=Eve",
        @"kp=child.name same=1 ctx=1 prior=1 old=Eve new=-",
        @"kp=child.name same=1 ctx=1 prior=0 old=Eve new=<null>",
    ];
    expect_line([NSString stringWithFormat:@"KVO_NESTED_COUNT count=%lu", (unsigned long)rec.records.count],
                [NSString stringWithFormat:@"KVO_NESTED_COUNT count=%lu", (unsigned long)expectedNested.count]);
    NSUInteger limit = rec.records.count < expectedNested.count ? rec.records.count : expectedNested.count;
    for (NSUInteger i = 0; i < limit; i++) {
        expect_line([NSString stringWithFormat:@"KVO_NESTED_%02lu %@", (unsigned long)(i + 1), rec.records[i]],
                    [NSString stringWithFormat:@"KVO_NESTED_%02lu %@", (unsigned long)(i + 1), expectedNested[i]]);
    }

    // 2. Three-level key path (child.child.name) and relay cleanup on removal.
    [rec.records removeAllObjects];
    KVONode *grand1 = [KVONode new];
    grand1.name = @"G1";
    KVONode *grand2 = [KVONode new];
    grand2.name = @"G2";
    child1.child = grand1;
    root.child = child1;
    [root addObserver:rec forKeyPath:@"child.child.name" options:oldNew context:&kCtx2];
    grand1.name = @"G1b";
    child1.child = grand2;
    grand1.name = @"G1ignored";
    grand2.name = @"G2b";
    [root removeObserver:rec forKeyPath:@"child.child.name" context:&kCtx2];
    grand2.name = @"G2after";

    NSArray<NSString *> *expectedDeep = @[
        @"kp=child.child.name same=1 ctx=2 prior=0 old=G1 new=G1b",
        @"kp=child.child.name same=1 ctx=2 prior=0 old=G1b new=G2",
        @"kp=child.child.name same=1 ctx=2 prior=0 old=G2 new=G2b",
    ];
    expect_line([NSString stringWithFormat:@"KVO_DEEP_COUNT count=%lu", (unsigned long)rec.records.count],
                [NSString stringWithFormat:@"KVO_DEEP_COUNT count=%lu", (unsigned long)expectedDeep.count]);
    limit = rec.records.count < expectedDeep.count ? rec.records.count : expectedDeep.count;
    for (NSUInteger i = 0; i < limit; i++) {
        expect_line([NSString stringWithFormat:@"KVO_DEEP_%02lu %@", (unsigned long)(i + 1), rec.records[i]],
                    [NSString stringWithFormat:@"KVO_DEEP_%02lu %@", (unsigned long)(i + 1), expectedDeep[i]]);
    }

    // 3. Shared intermediate (child.name and alt.name) and context-selective removal.
    [rec.records removeAllObjects];
    KVONode *shared = [KVONode new];
    shared.name = @"S0";
    KVONode *other = [KVONode new];
    other.name = @"O0";
    root.child = shared;
    root.alt = shared;
    [root addObserver:rec forKeyPath:@"child.name" options:oldNew context:&kCtx1];
    [root addObserver:rec forKeyPath:@"alt.name" options:oldNew context:&kCtx2];
    [root addObserver:rec forKeyPath:@"alt.name" options:oldNew context:&kCtx3];
    shared.name = @"S1";
    // Multiple observers on the same object may fire in any order on Foundation; check set membership.
    BOOL hasChild = [rec.records containsObject:@"kp=child.name same=1 ctx=1 prior=0 old=S0 new=S1"];
    BOOL hasAlt2 = [rec.records containsObject:@"kp=alt.name same=1 ctx=2 prior=0 old=S0 new=S1"];
    BOOL hasAlt3 = [rec.records containsObject:@"kp=alt.name same=1 ctx=3 prior=0 old=S0 new=S1"];
    expect_line([NSString stringWithFormat:@"KVO_SHARED_FANOUT count=%lu child=%d alt2=%d alt3=%d",
                 (unsigned long)rec.records.count, hasChild, hasAlt2, hasAlt3],
                @"KVO_SHARED_FANOUT count=3 child=1 alt2=1 alt3=1");

    [rec.records removeAllObjects];
    root.child = other;
    [root removeObserver:rec forKeyPath:@"alt.name" context:&kCtx2];
    shared.name = @"S2";
    other.name = @"O1";
    [root removeObserver:rec forKeyPath:@"child.name" context:&kCtx1];
    [root removeObserver:rec forKeyPath:@"alt.name" context:&kCtx3];

    NSArray<NSString *> *expectedSharedAfter = @[
        @"kp=child.name same=1 ctx=1 prior=0 old=S1 new=O0",
        @"kp=alt.name same=1 ctx=3 prior=0 old=S1 new=S2",
        @"kp=child.name same=1 ctx=1 prior=0 old=O0 new=O1",
    ];
    expect_line([NSString stringWithFormat:@"KVO_SHARED_AFTER_COUNT count=%lu", (unsigned long)rec.records.count],
                [NSString stringWithFormat:@"KVO_SHARED_AFTER_COUNT count=%lu", (unsigned long)expectedSharedAfter.count]);
    limit = rec.records.count < expectedSharedAfter.count ? rec.records.count : expectedSharedAfter.count;
    for (NSUInteger i = 0; i < limit; i++) {
        expect_line([NSString stringWithFormat:@"KVO_SHARED_AFTER_%02lu %@", (unsigned long)(i + 1), rec.records[i]],
                    [NSString stringWithFormat:@"KVO_SHARED_AFTER_%02lu %@", (unsigned long)(i + 1), expectedSharedAfter[i]]);
    }

    // 4. Inherited +accessInstanceVariablesDirectly (deny vs allow) on read and write.
    KVCIvarDenySub *deny = [KVCIvarDenySub new];
    BOOL denyReadRaised = NO;
    @try {
        (void)[deny valueForKey:@"secret"];
    } @catch (NSException *ex) {
        denyReadRaised = [ex.name isEqualToString:NSUndefinedKeyException];
    }
    BOOL denyWriteRaised = NO;
    @try {
        [deny setValue:@42 forKey:@"secret"];
    } @catch (NSException *ex) {
        denyWriteRaised = [ex.name isEqualToString:NSUndefinedKeyException];
    }
    expect_line([NSString stringWithFormat:@"KVC_INHERITED_DENY readRaised=%d writeRaised=%d secret=%ld",
                 denyReadRaised, denyWriteRaised, (long)[deny peekSecret]],
                @"KVC_INHERITED_DENY readRaised=1 writeRaised=1 secret=7");

    KVCIvarAllowSub *allow = [KVCIvarAllowSub new];
    NSInteger beforeAllow = [[allow valueForKey:@"secret"] integerValue];
    [allow setValue:@42 forKey:@"secret"];
    NSInteger afterAllow = [allow peekSecret];
    expect_line([NSString stringWithFormat:@"KVC_INHERITED_ALLOW before=%ld after=%ld",
                 (long)beforeAllow, (long)afterAllow],
                @"KVC_INHERITED_ALLOW before=7 after=42");

    // 5. Unknown later key-path component in both valueForKeyPath: and setValue:forKeyPath:.
    root.name = @"Leaf";
    BOOL getPathRaised = NO;
    @try {
        (void)[root valueForKeyPath:@"name.missing"];
    } @catch (NSException *ex) {
        getPathRaised = [ex.name isEqualToString:NSUndefinedKeyException];
    }
    BOOL setPathRaised = NO;
    @try {
        [root setValue:@1 forKeyPath:@"name.missing"];
    } @catch (NSException *ex) {
        setPathRaised = [ex.name isEqualToString:NSUndefinedKeyException];
    }
    expect_line([NSString stringWithFormat:@"KVC_LATER_KEYPATH getRaised=%d setRaised=%d",
                 getPathRaised, setPathRaised],
                @"KVC_LATER_KEYPATH getRaised=1 setRaised=1");

    // 6. Manual KVO on nested leaf key.
    [rec.records removeAllObjects];
    root.child = child1;
    child1.manualValue = 10;
    [root addObserver:rec forKeyPath:@"child.manualValue" options:oldNew context:&kCtx1];
    child1.manualValue = 25;
    [root removeObserver:rec forKeyPath:@"child.manualValue" context:&kCtx1];
    expect_line([NSString stringWithFormat:@"KVO_MANUAL_NESTED count=%lu entry=%@",
                 (unsigned long)rec.records.count,
                 rec.records.count > 0 ? rec.records[0] : @"none"],
                @"KVO_MANUAL_NESTED count=1 entry=kp=child.manualValue same=1 ctx=1 prior=0 old=10 new=25");

    emit_string([NSString stringWithFormat:@"D3_KVO_SUMMARY checks=%d failures=%d", sChecks, sFailures]);
    statusLabel.text = sFailures == 0 ? @"D3_KVO_OK" : [NSString stringWithFormat:@"D3_KVO_FAIL_%d", sFailures];
}

@end
