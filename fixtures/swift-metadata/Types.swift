import Swift

/// A protocol with a stored-property requirement.
public protocol Named {
    var name: String { get }
}

/// A second protocol with a different requirement.
public protocol Measured {
    var size: Int { get }
}

/// A struct with two stored properties.
public struct Point {
    public var x: Int
    public var y: Int

    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }
}

/// A generic struct with two type parameters.
public struct Pair<First, Second> {
    public var first: First
    public var second: Second

    public init(first: First, second: Second) {
        self.first = first
        self.second = second
    }
}

/// A final class with a stored property and a struct field.
public final class Widget: Named, Measured {
    public let name: String
    public var point: Point

    public init(name: String, point: Point) {
        self.name = name
        self.point = point
    }

    public var size: Int { point.x + point.y }
}

/// An enum with two empty cases and a raw value.
public enum Mode: Int {
    case idle
    case running
}

/// A retroactively declared conformance of an existing struct.
extension Point: Named {
    public var name: String { "point" }
}

@_cdecl("swift_metadata_anchor")
public func swift_metadata_anchor() -> Int32 {
    let point = Point(x: 1, y: 2)
    let widget = Widget(name: "widget", point: point)
    let pair = Pair(first: point, second: widget)
    let mode: Mode = .running
    let named: Named = widget
    return Int32(pair.first.x + named.name.count + widget.size + mode.rawValue)
}
