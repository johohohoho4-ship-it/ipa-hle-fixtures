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
    return [
        "VL_CALL=\(probe.value)",
        "VL_SIZE=\(valueLayoutSize(probe))",
        "VL_BLOCK=\(block.value)",
        "VL_BLOCK_SIZE=\(blockLayoutSize(block))",
        "VL_C=\(c.value)",
        "VL_C_SIZE=\(cLayoutSize(c))",
    ]
}
