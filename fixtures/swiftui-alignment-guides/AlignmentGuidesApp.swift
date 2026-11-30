import SwiftUI
import Darwin

/// One `SWA_` line per measured view; the simulator console file keeps stdout.
func fixtureLog(_ line: String) {
    let text = line + "\n"
    _ = text.withCString { write(1, $0, strlen($0)) }
}

/// Collects the global frames of all measured views and prints them sorted once
/// the first layout pass is over, so the order does not depend on appearance order.
final class FrameLog: ObservableObject {
    static let shared = FrameLog()
    @Published private(set) var done = false

    private var frames: [String: String] = [:]
    private var scheduled = false
    private let lock = NSLock()

    func record(_ name: String, _ frame: CGRect) {
        let text = String(format: "%.2f,%.2f,%.2f,%.2f",
                          frame.minX, frame.minY, frame.width, frame.height)
        lock.lock()
        frames[name] = text
        let first = !scheduled
        if first { scheduled = true }
        lock.unlock()
        if first {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.flush() }
        }
    }

    private func flush() {
        lock.lock()
        let snapshot = frames
        lock.unlock()
        for name in snapshot.keys.sorted() {
            fixtureLog("SWA_\(name)=\(snapshot[name]!)")
        }
        fixtureLog("SWA_DONE")
        done = true
    }
}

struct Measured: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        content.background(GeometryReader { proxy in
            Color.clear.onAppear {
                FrameLog.shared.record(name, proxy.frame(in: .global))
            }
        })
    }
}

/// A ViewBuilder tuple: the HLE lays it out as a `group` node, SwiftUI flattens it into the
/// enclosing stack. (`SwiftUI.Group` itself is a different type and not modelled.)
@ViewBuilder
private func guidedPair() -> some View {
    Color.red.frame(width: 100, height: 12).measured("groupst.a")
        .alignmentGuide(.leading) { _ in 20 }
    Color.blue.frame(width: 50, height: 12).measured("groupst.b")
}

extension View {
    func measured(_ name: String) -> some View {
        modifier(Measured(name: name))
    }

    /// Each case is one row of the leading-aligned root stack. Its explicit leading guide 0 keeps
    /// the guides inside the case from moving it against the other rows (an explicit guide
    /// overrides the one its content reports).
    func row() -> some View {
        alignmentGuide(.leading) { _ in 0 }
    }
}

@main
struct SwiftUIAlignmentGuidesApp: App {
    init() {
#if targetEnvironment(simulator)
        let log = NSTemporaryDirectory() + "ipa-hle-console.log"
        log.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        fixtureLog("SWA_START")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// Explicit alignment guides in stacks, a ZStack, frames and a background, the default guides a
/// closure reads, and how a container passes its children's explicit guides on.
struct ContentView: View {
    @ObservedObject private var log = FrameLog.shared
    @State private var showSheet = false
    @State private var showEdges = false

    var body: some View {
        // a GeometryReader places its content at its top-leading corner without asking its guides
        GeometryReader { _ in
            VStack(alignment: .leading, spacing: 8) {
                // leading: the guided view moves left of the stack's line, the stack grows
                VStack(alignment: .leading, spacing: 0) {
                    Color.red.frame(width: 100, height: 12).measured("vlead.a")
                        .alignmentGuide(.leading) { _ in 20 }
                    Color.blue.frame(width: 50, height: 12).measured("vlead.b")
                }.measured("vlead").row()

                // trailing from the default trailing guide
                VStack(alignment: .trailing, spacing: 0) {
                    Color.red.frame(width: 100, height: 12).measured("vtrail.a")
                        .alignmentGuide(.trailing) { d in d[.trailing] - 30 }
                    Color.blue.frame(width: 50, height: 12).measured("vtrail.b")
                }.measured("vtrail").row()

                // center on the leading edge
                VStack(alignment: .center, spacing: 0) {
                    Color.red.frame(width: 60, height: 12).measured("vcenter.a")
                        .alignmentGuide(HorizontalAlignment.center) { d in d[.leading] }
                    Color.blue.frame(width: 100, height: 12).measured("vcenter.b")
                }.measured("vcenter").row()

                // bottom from the height
                HStack(alignment: .bottom, spacing: 0) {
                    Color.red.frame(width: 30, height: 40).measured("hbottom.a")
                        .alignmentGuide(.bottom) { d in d.height / 2 }
                    Color.blue.frame(width: 30, height: 30).measured("hbottom.b")
                }.measured("hbottom").row()

                // vertical center on the top edge
                HStack(alignment: .center, spacing: 0) {
                    Color.red.frame(width: 30, height: 40).measured("hcenter.a")
                        .alignmentGuide(VerticalAlignment.center) { d in d[.top] }
                    Color.blue.frame(width: 30, height: 20).measured("hcenter.b")
                }.measured("hcenter").row()

                // both axes of a ZStack; the second view sticks out, the stack grows
                ZStack(alignment: .bottomTrailing) {
                    Color.red.frame(width: 100, height: 50).measured("zstack.a")
                    Color.blue.frame(width: 40, height: 30).measured("zstack.b")
                        .alignmentGuide(.trailing) { d in d[.trailing] - 20 }
                        .alignmentGuide(.bottom) { d in d[.bottom] - 10 }
                }.measured("zstack").row()

                // a frame puts the child's guide on its own
                Color.green.frame(width: 50, height: 12).measured("frame.child")
                    .alignmentGuide(.leading) { _ in 15 }
                    .frame(width: 150, alignment: .leading).measured("frame").row()

                // a flexible frame, trailing
                Color.purple.frame(width: 40, height: 12).measured("flex.child")
                    .alignmentGuide(.trailing) { d in d[.trailing] + 10 }
                    .frame(maxWidth: .infinity, alignment: .trailing).measured("flex").row()

                // a background's guide on its content's
                Color.gray.frame(width: 120, height: 12).measured("bg.content")
                    .background(Color.orange.frame(width: 30, height: 12).measured("bg.view")
                        .alignmentGuide(.leading) { _ in -10 }, alignment: .leading)
                    .row()

                // an HStack does not pass its child's explicit guide on to the outer stack (measured 28.11.2026)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 10) {
                        Color.red.frame(width: 40, height: 12).measured("nested.a")
                        Color.blue.frame(width: 60, height: 12).measured("nested.b")
                            .alignmentGuide(.leading) { d in d[.leading] }
                    }.measured("nested.row")
                    Color.green.frame(width: 80, height: 12).measured("nested.c")
                }.measured("nested").row()

                // padding adds its inset to the explicit guide inside
                VStack(alignment: .leading, spacing: 0) {
                    Color.red.frame(width: 50, height: 12).measured("padding.a")
                        .alignmentGuide(.leading) { _ in 10 }
                        .padding(.leading, 20).measured("padding.pad")
                    Color.blue.frame(width: 30, height: 12).measured("padding.b")
                }.measured("padding").row()

                // a closure reads the explicit guide set inside it
                VStack(alignment: .leading, spacing: 0) {
                    Color.red.frame(width: 50, height: 12).measured("twice.a")
                        .alignmentGuide(.leading) { _ in 10 }
                        .alignmentGuide(.leading) { d in d[.leading] + 5 }
                    Color.blue.frame(width: 50, height: 12).measured("twice.b")
                }.measured("twice").row()

                // an HStack's cross axis: its child's vertical guide does not pass on
                HStack(alignment: .top, spacing: 0) {
                    HStack(alignment: .top, spacing: 0) {
                        Color.red.frame(width: 30, height: 20).measured("hcross.a")
                            .alignmentGuide(.top) { _ in 10 }
                        Color.blue.frame(width: 30, height: 20).measured("hcross.b")
                    }.measured("hcross.inner")
                    Color.green.frame(width: 30, height: 20).measured("hcross.c")
                }.measured("hcross").row()

                // a VStack's main axis: its child's vertical guide does not pass on
                HStack(alignment: .top, spacing: 0) {
                    VStack(alignment: .center, spacing: 0) {
                        Color.red.frame(width: 20, height: 10).measured("vmain.a")
                        Color.blue.frame(width: 20, height: 10).measured("vmain.b")
                            .alignmentGuide(.top) { _ in 5 }
                    }.measured("vmain.inner")
                    Color.green.frame(width: 20, height: 20).measured("vmain.c")
                }.measured("vmain").row()

                // a ZStack's vertical axis: its child's vertical guide does not pass on
                HStack(alignment: .top, spacing: 0) {
                    ZStack(alignment: .top) {
                        Color.red.frame(width: 40, height: 20).measured("zvert.a")
                            .alignmentGuide(.top) { _ in 10 }
                        Color.blue.frame(width: 20, height: 20).measured("zvert.b")
                    }.measured("zvert.inner")
                    Color.green.frame(width: 20, height: 20).measured("zvert.c")
                }.measured("zvert").row()

                // a stack with one child passes its child's guide on (measured 29.11.2026)
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Color.red.frame(width: 50, height: 12).measured("single.a")
                            .alignmentGuide(.leading) { _ in 10 }
                    }.measured("single.inner")
                    Color.green.frame(width: 80, height: 12).measured("single.c")
                }.measured("single").row()

                // a frame passes its child's guide on with the child's offset
                VStack(alignment: .leading, spacing: 0) {
                    Color.red.frame(width: 50, height: 12).measured("fpass.child")
                        .alignmentGuide(.leading) { _ in 10 }
                        .frame(width: 100, alignment: .center).measured("fpass.frame")
                    Color.green.frame(width: 80, height: 12).measured("fpass.c")
                }.measured("fpass").row()

                // a ViewBuilder group in a stack is flattened into its children's guides
                VStack(alignment: .leading, spacing: 0) {
                    guidedPair()
                    Color.green.frame(width: 80, height: 12).measured("groupst.c")
                }.measured("groupst").row()

                Button("Show sheet") { showSheet = true }
                    .accessibilityIdentifier("guides.sheet")

                Text(log.done ? "SWA_DONE" : "running")
                    .accessibilityIdentifier("guides.status")
            }
            .padding(16)
        }
        .background(Color.white)
        .measured("root")
        .overlay(alignment: .topTrailing) {
            Button("Edges") { showEdges = true }
                .accessibilityIdentifier("guides.edges")
                .padding()
                .sheet(isPresented: $showEdges) { EdgesProbe() }
        }
        .sheet(isPresented: $showSheet) { SheetProbe() }
    }
}

/// Counts the calls of the sheet chain's guide closure (Sol's core review: nine one-child
/// ``ZStack``s asked it 409,427 times in one pass before ``9501fb96``).
final class SheetGuideCalls {
    static let shared = SheetGuideCalls()
    private let lock = NSLock()
    private var calls = 0

    func bump() -> CGFloat {
        lock.lock()
        calls += 1
        lock.unlock()
        return 10
    }

    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return calls
    }
}

/// Frames of the sheet's views; the root's ``FrameLog`` has already flushed, so the sheet
/// writes its own sorted block after its layout pass.
final class SheetFrameLog {
    static let shared = SheetFrameLog()
    private var frames: [String: String] = [:]
    private let lock = NSLock()

    func record(_ name: String, _ frame: CGRect) {
        let text = String(format: "%.2f,%.2f,%.2f,%.2f",
                          frame.minX, frame.minY, frame.width, frame.height)
        lock.lock()
        frames[name] = text
        lock.unlock()
    }

    func flush() {
        lock.lock()
        let snapshot = frames
        lock.unlock()
        for name in snapshot.keys.sorted() {
            fixtureLog("SWA_\(name)=\(snapshot[name]!)")
        }
        fixtureLog("SWA_SHEET_DONE")
    }
}

struct SheetMeasured: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        content.background(GeometryReader { proxy in
            Color.clear.onAppear {
                SheetFrameLog.shared.record(name, proxy.frame(in: .global))
            }
        })
    }
}

extension View {
    func sheetMeasured(_ name: String) -> some View {
        modifier(SheetMeasured(name: name))
    }
}

/// A presented sheet with nine nested one-child ``ZStack``s: the only child carries an explicit
/// leading guide 10, a second 80-point view sits beside the chain. Natively a sheet is its own
/// hosting controller with its own layout pass; the app logs the closure count and the frames.
struct SheetProbe: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    ZStack(alignment: .topLeading) {
                        ZStack(alignment: .topLeading) {
                            ZStack(alignment: .topLeading) {
                                ZStack(alignment: .topLeading) {
                                    ZStack(alignment: .topLeading) {
                                        ZStack(alignment: .topLeading) {
                                            ZStack(alignment: .topLeading) {
                                                ZStack(alignment: .topLeading) {
                                                    Color.red.frame(width: 50, height: 12).sheetMeasured("sheet.a")
                                                        .alignmentGuide(.leading) { _ in SheetGuideCalls.shared.bump() }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Color.green.frame(width: 80, height: 12).sheetMeasured("sheet.c")
            }.sheetMeasured("sheet.row")
            Text("SWA_SHEET_READY")
                .accessibilityIdentifier("sheet.status")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .sheetMeasured("sheet.content")
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                SheetFrameLog.shared.flush()
                fixtureLog("SWA_SHEET_CALLS=\(SheetGuideCalls.shared.count)")
            }
        }
    }
}


func edgeNumber(_ value: CGFloat?) -> String {
    value.map { String(format: "%.2f", $0) } ?? "nil"
}

func edgeRect(_ rect: CGRect) -> String {
    String(format: "%.2f,%.2f,%.2f,%.2f",
           rect.minX, rect.minY, rect.width, rect.height)
}

/// Calls of the custom ``Layout``'s ``sizeThatFits``/``placeSubviews`` in the edges probe.
/// The per-call lines name the proposals that the native counter only summed before.
final class EdgeLayoutCalls {
    static let shared = EdgeLayoutCalls()
    private let lock = NSLock()
    private var calls = 0
    private var places = 0
    private var marks = 0

    @discardableResult
    func size(_ proposal: ProposedViewSize) -> Int {
        lock.lock()
        calls += 1
        let number = calls
        lock.unlock()
        fixtureLog("SWE_custom_size \(number) w=\(edgeNumber(proposal.width)) h=\(edgeNumber(proposal.height))")
        return number
    }

    func place(_ bounds: CGRect, _ proposal: ProposedViewSize) {
        lock.lock()
        places += 1
        let number = places
        lock.unlock()
        fixtureLog("SWE_custom_place \(number) bounds=\(edgeRect(bounds)) "
                   + "proposal=\(edgeNumber(proposal.width)),\(edgeNumber(proposal.height))")
    }

    func mark(_ source: String) {
        lock.lock()
        marks += 1
        let number = marks
        lock.unlock()
        fixtureLog("SWE_custom_mark \(number) source=\(source)")
    }

    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return calls
    }

    var placeCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return places
    }

    var markCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return marks
    }
}

/// A small custom ``Layout``: its frame is fixed, but the number of times SwiftUI asks it is
/// the transitive call count that H3 left open.
struct CountingLayout: Layout {
    func makeCache(subviews: Subviews) -> () {
        EdgeLayoutCalls.shared.mark("makeCache")
        return ()
    }

    func updateCache(_ cache: inout (), subviews: Subviews) {
        EdgeLayoutCalls.shared.mark("updateCache")
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        EdgeLayoutCalls.shared.size(proposal)
        return CGSize(width: 40, height: 20)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        EdgeLayoutCalls.shared.place(bounds, proposal)
        for subview in subviews {
            subview.place(at: bounds.origin, proposal: ProposedViewSize(width: 40, height: 20))
        }
    }
}

/// Frames of the edges sheet, flushed after its own layout pass.
final class EdgeFrameLog {
    static let shared = EdgeFrameLog()
    private var frames: [String: String] = [:]
    private let lock = NSLock()

    func record(_ name: String, _ frame: CGRect) {
        let text = String(format: "%.2f,%.2f,%.2f,%.2f",
                          frame.minX, frame.minY, frame.width, frame.height)
        lock.lock()
        frames[name] = text
        lock.unlock()
    }

    func flush() {
        lock.lock()
        let snapshot = frames
        lock.unlock()
        for name in snapshot.keys.sorted() {
            fixtureLog("SWE_\(name)=\(snapshot[name]!)")
        }
        fixtureLog("SWE_DONE")
    }
}

struct EdgeMeasured: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        content.background(GeometryReader { proxy in
            Color.clear.onAppear {
                EdgeFrameLog.shared.record(name, proxy.frame(in: .global))
            }
        })
    }
}

extension View {
    func edgeMeasured(_ name: String) -> some View {
        modifier(EdgeMeasured(name: name))
    }
}

/// A second sheet for the two remaining H3 gaps: a multi-child stack whose two children both
/// carry explicit guides, and the transitive call count of a custom ``Layout`` in three nests.
struct EdgesProbe: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 0) {
                Color.red.frame(width: 20, height: 10)
                    .alignmentGuide(.top) { _ in 5 }
                    .edgeMeasured("pair.a")
                Color.blue.frame(width: 20, height: 10)
                    .alignmentGuide(.top) { _ in 15 }
                    .edgeMeasured("pair.b")
                Color.green.frame(width: 20, height: 20)
                    .edgeMeasured("pair.c")
            }.edgeMeasured("pair.row")
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        CountingLayout {
                            Color.red.frame(width: 40, height: 20)
                        }.edgeMeasured("custom.layout")
                    }.edgeMeasured("custom.v3")
                }.edgeMeasured("custom.v2")
            }.edgeMeasured("custom.v1")
            Text("SWE_DONE")
                .accessibilityIdentifier("edges.status")
        }
        .padding(16)
        .background(Color.white)
        .edgeMeasured("edges.content")
        .onAppear {
            EdgeLayoutCalls.shared.mark("edges-appear")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                EdgeFrameLog.shared.flush()
                fixtureLog("SWE_custom_calls=\(EdgeLayoutCalls.shared.count)")
                fixtureLog("SWE_custom_places=\(EdgeLayoutCalls.shared.placeCount)")
                fixtureLog("SWE_custom_marks=\(EdgeLayoutCalls.shared.markCount)")
            }
        }
    }
}
