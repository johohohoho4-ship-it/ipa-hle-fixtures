#import "ViewController.h"

#import <exception>
#import <limits>
#import <new>
#import <stdexcept>
#import <string>
#import <vector>
#include <stdarg.h>
#include <stdio.h>

// C7 fixture: the open C++ exception cases left by exceptions-2.
// Pointer types in a catch, exception specifications, copy constructors
// of libc++ classes, std::bad_alloc from new, and dynamic_cast down/cross
// from both A subobjects of one most-derived object.
// Each case prints one EX3_ line; EX3_DONE closes the run.

static void ex3_line(const char *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    vprintf(format, arguments);
    va_end(arguments);
    printf("\n");
    fflush(stdout);
}

struct A {
    virtual ~A() {}
    int a = 1;
};

struct B {
    virtual ~B() {}
    int b = 7;
};

struct C : A, B {};

struct M : A {
    int m = 2;
};

struct N : A {
    int n = 3;
};

struct O : M, N {
    int o = 4;
};

struct P : A {
    int p = 5;
};

static void catchPointer(void) {
    C *object = new C();
    try {
        throw object;
    } catch (B *base) {
        long offset = (const char *)base - (const char *)object;
        ex3_line("EX3_CATCH_PTR=caught:1 b:%d offset:%ld", base->b, offset);
        delete object;
        return;
    } catch (...) {
    }
    ex3_line("EX3_CATCH_PTR=caught:0");
    delete object;
}

static void catchVoid(void) {
    A *object = new A();
    try {
        throw object;
    } catch (void *raw) {
        ex3_line("EX3_CATCH_VOID=caught:1 same:%d", raw == (void *)object ? 1 : 0);
        delete object;
        return;
    } catch (...) {
    }
    ex3_line("EX3_CATCH_VOID=caught:0");
    delete object;
}

static void catchDownPointer(void) {
    B *object = new B();
    try {
        throw object;
    } catch (C *derived) {
        (void)derived;
        ex3_line("EX3_CATCH_DOWN=caught:1");
        delete object;
        return;
    } catch (...) {
    }
    ex3_line("EX3_CATCH_DOWN=caught:0");
    delete object;
}

static void dynamicCasts(void) {
    O object;
    A *first = static_cast<A *>(static_cast<M *>(&object));
    A *second = static_cast<A *>(static_cast<N *>(&object));
    O *down1 = dynamic_cast<O *>(first);
    O *down2 = dynamic_cast<O *>(second);
    N *cross1 = dynamic_cast<N *>(first);
    M *cross2 = dynamic_cast<M *>(second);
    void *whole1 = dynamic_cast<void *>(first);
    void *whole2 = dynamic_cast<void *>(second);
    P *none = dynamic_cast<P *>(first);
    long offset = (const char *)second - (const char *)&object;

    ex3_line("EX3_DYN_DOWN=down1:%d down2:%d whole1:%d whole2:%d",
             down1 == &object, down2 == &object,
             whole1 == (void *)&object, whole2 == (void *)&object);
    ex3_line("EX3_DYN_CROSS=cross1:%d cross2:%d offset:%ld",
             cross1 == static_cast<N *>(&object),
             cross2 == static_cast<M *>(&object), offset);
    ex3_line("EX3_DYN_NULL=null:%d", none == nullptr ? 1 : 0);
}

static int noexceptFunction() noexcept {
    return 3;
}

static void throwingFunction() noexcept(false) {
    throw std::runtime_error("spec");
}

static void exceptionSpecifications(void) {
    ex3_line("EX3_NOEXCEPT=fn:%d fn_false:%d call:%d",
             noexcept(noexceptFunction()), noexcept(throwingFunction()), noexceptFunction());
    try {
        throwingFunction();
    } catch (const std::exception &error) {
        ex3_line("EX3_SPEC=caught:1 what:%s", error.what());
        return;
    }
    ex3_line("EX3_SPEC=caught:0");
}

static bool sameText(const std::string &left, const std::string &right) {
    if (left.size() != right.size()) {
        return false;
    }
    for (std::size_t index = 0; index < left.size(); ++index) {
        if (left[index] != right[index]) {
            return false;
        }
    }
    return true;
}

static void copyStringAndVector(void) {
    std::string original(40, 'x');
    std::string copied(original);
    ex3_line("EX3_COPY_STRING=equal:%d distinct:%d len:%ld",
             sameText(original, copied), original.data() != copied.data(), (long)copied.size());
    std::vector<int> values{1, 2, 3};
    std::vector<int> duplicate(values);
    bool sameValues = values.size() == duplicate.size();
    for (std::size_t index = 0; sameValues && index < values.size(); ++index) {
        sameValues = values[index] == duplicate[index];
    }
    ex3_line("EX3_COPY_VECTOR=equal:%d size:%ld sum:%d distinct:%d",
             sameValues, (long)duplicate.size(),
             duplicate[0] + duplicate[1] + duplicate[2],
             values.data() != duplicate.data());
}

static void copyExceptionClasses(void) {
    std::runtime_error original("copy-message");
    std::runtime_error copied(original);
    ex3_line("EX3_COPY_EXCEPTION=what:%s", copied.what());
    std::out_of_range range("range-copy");
    std::out_of_range rangeCopy(range);
    ex3_line("EX3_COPY_OUT_OF_RANGE=what:%s", rangeCopy.what());
}

static void badAlloc(void) {
    volatile std::size_t huge = std::numeric_limits<std::size_t>::max() / 2;
    try {
        void *block = ::operator new(huge);
        ::operator delete(block);
    } catch (const std::bad_alloc &error) {
        ex3_line("EX3_BADALLOC=caught:1 what:%s", error.what());
        return;
    }
    ex3_line("EX3_BADALLOC=caught:0");
}

@interface ViewController ()
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentCenter;
    content.spacing = 24;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:content];

    UILabel *title = [[UILabel alloc] init];
    title.accessibilityIdentifier = @"ex3.title";
    title.text = @"Exceptions3 Fixture";
    title.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    [content addArrangedSubview:title];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.accessibilityIdentifier = @"ex3.status";
    self.statusLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    [content addArrangedSubview:self.statusLabel];

    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintGreaterThanOrEqualToAnchor:safeArea.leadingAnchor constant:20],
        [content.trailingAnchor constraintLessThanOrEqualToAnchor:safeArea.trailingAnchor constant:-20],
        [content.centerYAnchor constraintEqualToAnchor:safeArea.centerYAnchor]
    ]];

    catchPointer();
    catchVoid();
    catchDownPointer();
    dynamicCasts();
    exceptionSpecifications();
    copyStringAndVector();
    copyExceptionClasses();
    badAlloc();
    ex3_line("EX3_DONE");
    self.statusLabel.text = @"EX3_DONE";
}

@end
