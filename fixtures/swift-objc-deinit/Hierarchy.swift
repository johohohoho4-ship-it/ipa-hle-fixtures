import UIKit

/// Swift leaf -> own Objective-C intermediate -> UIViewController.
final class E5Leaf: E5Middle {
    deinit { e5_mark(11) }
}

/// Pure Swift probe: a cast to it must use the Swift class match instead of
/// the Objective-C kind test. `E5Leaf` is not an `E5Probe`, so the result is 0.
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
        var object: AnyObject? = e5_hidden_type(E5Leaf())
        e5_mark_count(5, object)

        do {
            let middle = object as? E5Middle
            let controller = object as? UIViewController
            e5_mark(middle != nil ? 1 : 2)
            e5_mark(controller != nil ? 3 : 4)
        }

        let probe = object as? E5Probe
        e5_mark(probe == nil ? 12 : 13)

        e5_retain(object!)
        e5_mark_count(6, object!)
        e5_release(object!)
        e5_mark_count(7, object!)

        e5_mark(8)
        object = nil
        e5_mark(9)
    }
    // Give UIKit/Foundation one run-loop turn to drain any remaining autoreleases.
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.2))
    e5_mark(10)
}
