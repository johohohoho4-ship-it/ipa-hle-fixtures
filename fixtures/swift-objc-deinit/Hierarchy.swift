import UIKit

/// Swift leaf -> own Objective-C intermediate -> UIViewController.
final class E5Leaf: E5Middle {
    deinit { e5_mark(11) }
}

/// Pure Swift control class: its instances are allocated by `swift_allocObject`,
/// so a hidden-type cast to it exercises the Swift class match
/// (`_swift_class_match`) instead of the Objective-C kind test. `E5Leaf` itself
/// inherits an Objective-C class and takes the Objective-C cast path.
final class E5Probe {}

/// Returns the object as `AnyObject`, so the caller cannot see the static type.
/// The following `as?` has to ask the runtime (no compile-time upcast).
@inline(never)
private func e5_hidden_type(_ value: AnyObject) -> AnyObject {
    return value
}

func runE5() {
    e5_mark(0)
    autoreleasepool {
        let object: AnyObject? = e5_hidden_type(E5Leaf())
        e5_mark_count(5, object)

        let middle = object as? E5Middle
        let controller = object as? UIViewController
        e5_mark(middle != nil ? 1 : 2)
        e5_mark(controller != nil ? 3 : 4)

        let probeObject: AnyObject = e5_hidden_type(E5Probe())
        let probe = probeObject as? E5Probe
        e5_mark(probe == nil ? 12 : 13)

        if let object = object {
            e5_retain(object)
            e5_mark_count(6, object)
            e5_release(object)
            e5_mark_count(7, object)
        }

        e5_mark(8)
    }
    e5_mark(9)
    // Give UIKit/Foundation one run-loop turn to drain any remaining autoreleases.
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.2))
    e5_mark(10)
}
