import UIKit

/// Swift leaf -> own Objective-C intermediate -> UIViewController.
final class E5Leaf: E5Middle {
    deinit { e5_mark(11) }
}

func runE5() {
    e5_mark(0)
    autoreleasepool {
        var leaf: E5Leaf? = E5Leaf()
        e5_mark_count(5, leaf)

        let middle = leaf as? E5Middle
        let controller = leaf as? UIViewController
        e5_mark(middle != nil ? 1 : 2)
        e5_mark(controller != nil ? 3 : 4)

        if let object = leaf {
            e5_retain(object)
            e5_mark_count(6, object)
            e5_release(object)
            e5_mark_count(7, object)
        }

        e5_mark(8)
        leaf = nil
        e5_mark(9)
    }
    // Give UIKit/Foundation one run-loop turn to drain any remaining autoreleases.
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.2))
    e5_mark(10)
}
