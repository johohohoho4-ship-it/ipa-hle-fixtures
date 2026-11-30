import Foundation

/// C8 fixture: generic structs with function fields. Their generic metadata
/// completion lays the fields out via `swift_initStructMetadata`; a value
/// witness table of an imported function type must not be mistaken for one
/// the HLE models.
@_alignment(16) struct EmptyAligned {}

struct ThinFunctionProbe<T> {
    var callback: @convention(thin) () -> Void
    var value: T
}

struct BlockFunctionProbe<T> {
    var callback: @convention(block) () -> Void
    var value: T
}

struct CFunctionProbe<T> {
    var callback: @convention(c) () -> Void
    var value: T
}

@inline(never) func valueLayoutNoop() {}
func valueLayoutCNoop() {}

@inline(never) func valueLayoutSize<T>(_ probe: ThinFunctionProbe<T>) -> Int {
    probe.callback()
    return MemoryLayout<ThinFunctionProbe<T>>.size
}

@inline(never) func blockLayoutSize<T>(_ probe: BlockFunctionProbe<T>) -> Int {
    MemoryLayout<BlockFunctionProbe<T>>.size
}

@inline(never) func cLayoutSize<T>(_ probe: CFunctionProbe<T>) -> Int {
    MemoryLayout<CFunctionProbe<T>>.size
}

@inline(never) func valueLayoutChecks() -> [String] {
    let probe = ThinFunctionProbe(callback: valueLayoutNoop, value: 7)
    let block = BlockFunctionProbe(callback: {}, value: 7)
    let c = CFunctionProbe(callback: valueLayoutCNoop, value: 7)
    let optional = OptionalClosureProbe<Int>(callback: nil, value: 7)
    let setIndexLayout = MemoryLayout<SetIndexProbe<Int>>.size
    let dictionaryIndexLayout = MemoryLayout<DictionaryIndexProbe<Int>>.size
    let stringIndexLayout = MemoryLayout<StringIndexProbe<Int>>.size
    let emptyAlignedSize = MemoryLayout<EmptyAligned>.size
    let emptyAlignedStride = MemoryLayout<EmptyAligned>.stride
    let blockClass = BlockClassProbe(callback: {}, value: 7)
    let thinClass = ThinClassProbe(callback: valueLayoutNoop, value: 7)
    return [
        "VL_EMPTY_SIZE=\(emptyAlignedSize)",
        "VL_EMPTY_STRIDE=\(emptyAlignedStride)",
        "VL_CALL=\(probe.value)",
        "VL_SIZE=\(valueLayoutSize(probe))",
        "VL_BLOCK=\(block.value)",
        "VL_BLOCK_SIZE=\(blockLayoutSize(block))",
        "VL_C=\(c.value)",
        "VL_C_SIZE=\(cLayoutSize(c))",
        "VL_OPTIONAL=\(optional.value)",
        "VL_OPTIONAL_SIZE=\(optionalClosureSize(optional))",
        "VL_SET_INDEX_SIZE=\(setIndexLayout)",
        "VL_DICT_INDEX_SIZE=\(dictionaryIndexLayout)",
        "VL_STRING_INDEX_SIZE=\(stringIndexLayout)",
        "VL_BLOCK_CLASS=\(blockClass.value)",
        "VL_BLOCK_CLASS_SIZE=\(MemoryLayout<BlockClassProbe<Int>>.size)",
        "VL_THIN_CLASS=\(thinClass.value)",
        "VL_THIN_CLASS_SIZE=\(MemoryLayout<ThinClassProbe<Int>>.size)",
    ]
}

struct OptionalClosureProbe<T> {
    var callback: (() -> Void)?
    var value: T
}

struct SetIndexProbe<T> {
    var index: Set<Int>.Index
    var value: T
}

struct DictionaryIndexProbe<T> {
    var index: Dictionary<Int, Int>.Index
    var value: T
}

struct StringIndexProbe<T> {
    var index: String.Index
    var value: T
}

@inline(never) func optionalClosureSize<T>(_ probe: OptionalClosureProbe<T>) -> Int {
    MemoryLayout<OptionalClosureProbe<T>>.size
}

@inline(never) func setIndexSize<T>(_ probe: SetIndexProbe<T>) -> Int {
    MemoryLayout<SetIndexProbe<T>>.size
}

@inline(never) func dictionaryIndexSize<T>(_ probe: DictionaryIndexProbe<T>) -> Int {
    MemoryLayout<DictionaryIndexProbe<T>>.size
}

@inline(never) func stringIndexSize<T>(_ probe: StringIndexProbe<T>) -> Int {
    MemoryLayout<StringIndexProbe<T>>.size
}

final class BlockClassProbe<T> {
    var callback: @convention(block) () -> Void
    var value: T

    init(callback: @escaping @convention(block) () -> Void, value: T) {
        self.callback = callback
        self.value = value
    }
}

final class ThinClassProbe<T> {
    var callback: @convention(thin) () -> Void
    var value: T

    init(callback: @escaping @convention(thin) () -> Void, value: T) {
        self.callback = callback
        self.value = value
    }
}
