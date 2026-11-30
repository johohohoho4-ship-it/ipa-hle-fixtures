import Foundation

/// C8 fixture: generic structs with function fields. Their generic metadata
/// completion lays the fields out via `swift_initStructMetadata`; a value
/// witness table of an imported function type must not be mistaken for one
/// the HLE models.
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
    let set = Set([1])
    let setIndex = SetIndexProbe(index: set.startIndex, value: 7)
    let dictionary = Dictionary(uniqueKeysWithValues: [(1, 1)])
    let dictionaryIndex = DictionaryIndexProbe(index: dictionary.startIndex, value: 7)
    return [
        "VL_CALL=\(probe.value)",
        "VL_SIZE=\(valueLayoutSize(probe))",
        "VL_BLOCK=\(block.value)",
        "VL_BLOCK_SIZE=\(blockLayoutSize(block))",
        "VL_C=\(c.value)",
        "VL_C_SIZE=\(cLayoutSize(c))",
        "VL_OPTIONAL=\(optional.value)",
        "VL_OPTIONAL_SIZE=\(optionalClosureSize(optional))",
        "VL_SET_INDEX=\(setIndex.value)",
        "VL_SET_INDEX_SIZE=\(setIndexSize(setIndex))",
        "VL_DICT_INDEX=\(dictionaryIndex.value)",
        "VL_DICT_INDEX_SIZE=\(dictionaryIndexSize(dictionaryIndex))",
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

@inline(never) func optionalClosureSize<T>(_ probe: OptionalClosureProbe<T>) -> Int {
    MemoryLayout<OptionalClosureProbe<T>>.size
}

@inline(never) func setIndexSize<T>(_ probe: SetIndexProbe<T>) -> Int {
    MemoryLayout<SetIndexProbe<T>>.size
}

@inline(never) func dictionaryIndexSize<T>(_ probe: DictionaryIndexProbe<T>) -> Int {
    MemoryLayout<DictionaryIndexProbe<T>>.size
}
