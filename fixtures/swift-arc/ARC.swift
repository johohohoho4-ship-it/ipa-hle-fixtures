import Darwin
import UIKit

func e2Log(_ line: String) {
    let text = line + "\n"
    _ = text.withCString { write(1, $0, strlen($0)) }
}

final class StrongA {
    deinit { e2Log("E2_DEINIT StrongA") }
}

final class WeakB {
    deinit { e2Log("E2_DEINIT WeakB") }
}

final class UnownedC {
    deinit { e2Log("E2_DEINIT UnownedC") }
}

final class BridgeD {
    deinit { e2Log("E2_DEINIT BridgeD") }
}

final class Holder {
    unowned let target: UnownedC
    init(_ target: UnownedC) { self.target = target }
}

final class Box {
    var value: Int
    init(value: Int) { self.value = value }
}

func runARC() {
    e2Log("E2_START")
    do {
        var first: StrongA? = StrongA()
        var second = first
        e2Log("E2_STRONG same=\(first === second)")

        weak var weakRef: WeakB?
        var weakOwner: WeakB? = WeakB()
        weakRef = weakOwner
        e2Log("E2_WEAK alive=\(weakRef != nil)")
        weakOwner = nil
        second = nil
        first = nil
        e2Log("E2_WEAK cleared=\(weakRef == nil)")

        var unownedOwner: UnownedC? = UnownedC()
        let holder = Holder(unownedOwner!)
        e2Log("E2_UNOWNED same=\(holder.target === unownedOwner)")
        unownedOwner = nil
        withExtendedLifetime(holder) {
            e2Log("E2_UNOWNED holder_alive=1")
        }

        var bridgeValue: AnyObject? = BridgeD()
        let bridgeBack = bridgeValue as? BridgeD
        e2Log("E2_BRIDGE back=\(bridgeBack != nil)")
        bridgeValue = nil

        var box = Box(value: 1)
        e2Log("E2_COW unique_before=\(isKnownUniquelyReferenced(&box))")
        let copy = box
        e2Log("E2_COW unique_after=\(isKnownUniquelyReferenced(&box)) copy=\(copy.value)")
    }
    e2Log("E2_DONE")
}
