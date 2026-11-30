import Foundation

/// C8 fixture: a generic struct with a thin-function field. The generic metadata
/// completion must lay the field out via `swift_initStructMetadata`; its value
/// witness table is an imported data symbol the HLE does not model.
struct ThinFunctionProbe<T> {
    var callback: @convention(thin) () -> Void
    var value: T
}

@inline(never) func valueLayoutNoop() {}

@inline(never) func valueLayoutSize<T>(_ probe: ThinFunctionProbe<T>) -> Int {
    probe.callback()
    return MemoryLayout<ThinFunctionProbe<T>>.size
}

@inline(never) func valueLayoutChecks() -> [String] {
    let probe = ThinFunctionProbe(callback: valueLayoutNoop, value: 7)
    let mirror = MirrorProbe(mirror: Mirror(reflecting: 7), value: 7)
    let block = BlockProbe(callback: {}, value: 7)
    return [
        "VL_CALL=\(probe.value)",
        "VL_SIZE=\(valueLayoutSize(probe))",
        "VL_MIRROR=\(mirror.value)",
        "VL_MIRROR_SIZE=\(mirrorProbeSize(mirror))",
        "VL_BLOCK=\(block.value)",
        "VL_BLOCK_SIZE=\(blockProbeSize(block))",
    ]
}

struct MirrorProbe<T> {
    var mirror: Mirror
    var value: T
}

@inline(never) func mirrorProbeSize<T>(_ probe: MirrorProbe<T>) -> Int {
    MemoryLayout<MirrorProbe<T>>.size
}

struct BlockProbe<T> {
    var callback: @convention(block) () -> Void
    var value: T
}

@inline(never) func blockProbeSize<T>(_ probe: BlockProbe<T>) -> Int {
    MemoryLayout<BlockProbe<T>>.size
}
