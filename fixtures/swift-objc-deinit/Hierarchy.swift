import UIKit

/// Swift leaf -> own Objective-C intermediate -> UIViewController.
final class E5Leaf: E5Middle {
    deinit { e5_log("E5_DEINIT E5Leaf") }
}

func runE5() {
    e5_log("E5_START")
    autoreleasepool {
        var leaf: E5Leaf? = E5Leaf()
        e5_log_count("E5_COUNT_INITIAL", leaf)

        let middle = leaf as? E5Middle
        let controller = leaf as? UIViewController
        e5_log(middle != nil ? "E5_CAST_MIDDLE=1" : "E5_CAST_MIDDLE=0")
        e5_log(controller != nil ? "E5_CAST_CONTROLLER=1" : "E5_CAST_CONTROLLER=0")

        if let object = leaf {
            e5_retain(object)
            e5_log_count("E5_COUNT_RETAINED", object)
            e5_release(object)
            e5_log_count("E5_COUNT_RELEASED", object)
        }

        e5_log("E5_RELEASE_BEGIN")
        leaf = nil
        e5_log("E5_RELEASE_END")
    }
    // Give UIKit/Foundation one run-loop turn to drain any remaining autoreleases.
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.2))
    e5_log("E5_DONE")
}
