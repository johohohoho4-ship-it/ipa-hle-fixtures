import Foundation

final class CC6Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func increment() {
        lock.lock()
        value += 1
        lock.unlock()
    }

    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}

enum CC6ChildError: Error {
    case first
    case second
}

enum CC6BodyError: Error {
    case body
}

func cc6ErrorName(_ error: Error) -> String {
    if let child = error as? CC6ChildError {
        switch child {
        case .first: return "child.first"
        case .second: return "child.second"
        }
    }
    if error is CC6BodyError { return "body" }
    return "other"
}

func concurrencyChecks6() async -> [String] {
    var lines: [String] = []
    lines.append("CC6_START")

    // 1: a throwing child plus a sibling that observes the cancellation.
    let siblingSawCancellation = CC6Counter()
    var childCaught = "none"
    do {
        try await withThrowingDiscardingTaskGroup { group in
            group.addTask {
                throw CC6ChildError.first
            }
            group.addTask {
                while !Task.isCancelled { await Task.yield() }
                siblingSawCancellation.increment()
            }
        }
    } catch {
        childCaught = cc6ErrorName(error)
    }
    lines.append("CC6_CHILD_THROWS=caught:\(childCaught),cancelledSibling:\(siblingSawCancellation.count)")

    // 2: two throwing children; the second throws only after it saw the first error's cancellation.
    let secondThrew = CC6Counter()
    var twoCaught = "none"
    do {
        try await withThrowingDiscardingTaskGroup { group in
            group.addTask {
                throw CC6ChildError.first
            }
            group.addTask {
                while !Task.isCancelled { await Task.yield() }
                secondThrew.increment()
                throw CC6ChildError.second
            }
        }
    } catch {
        twoCaught = cc6ErrorName(error)
    }
    lines.append("CC6_TWO_CHILD_THROWS=caught:\(twoCaught),secondThrew:\(secondThrew.count)")

    // 3: the child throws first, the body throws afterwards; which error leaves the group?
    let childThrew = CC6Counter()
    var bodyCaught = "none"
    do {
        try await withThrowingDiscardingTaskGroup { group in
            group.addTask {
                childThrew.increment()
                throw CC6ChildError.second
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
            throw CC6BodyError.body
        }
    } catch {
        bodyCaught = cc6ErrorName(error)
    }
    lines.append("CC6_BODY_AND_CHILD_THROW=caught:\(bodyCaught),childThrew:\(childThrew.count)")
    return lines
}
