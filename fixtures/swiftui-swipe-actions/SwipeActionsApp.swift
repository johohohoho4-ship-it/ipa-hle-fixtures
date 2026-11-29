import SwiftUI
import UIKit
import Darwin

/// One `SWSA_` line per measured view or action call; the simulator console file
/// keeps stdout. The revealed buttons are measured by the UI test (XCUIElement
/// frames), so the app itself needs nothing but SwiftUI.
func fixtureLog(_ line: String) {
    let text = line + "\n"
    _ = text.withCString { write(1, $0, strlen($0)) }
}

/// Collects the global frames of the measured views and prints them sorted once
/// the first layout pass is over.
final class FrameLog {
    static let shared = FrameLog()

    private var frames: [String: CGRect] = [:]
    private var scheduled = false
    private let lock = NSLock()

    func record(_ name: String, _ frame: CGRect) {
        lock.lock()
        frames[name] = frame
        let first = !scheduled
        if first { scheduled = true }
        lock.unlock()
        if first {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.flush() }
        }
    }

    private func text(_ frame: CGRect) -> String {
        String(format: "%.2f,%.2f,%.2f,%.2f", frame.minX, frame.minY, frame.width, frame.height)
    }

    private func flush() {
        lock.lock()
        let snapshot = frames
        lock.unlock()
        for name in snapshot.keys.sorted() {
            fixtureLog("SWSA_\(name)=\(text(snapshot[name]!))")
        }
        fixtureLog("SWSA_DONE")
        Actions.shared.ready()
    }
}

/// The swipe actions' calls, numbered; the status shows the last one.
final class Actions: ObservableObject {
    static let shared = Actions()
    @Published private(set) var status = "running"
    private var count = 0

    func ready() {
        status = "ready"
    }

    func run(_ name: String) {
        count += 1
        fixtureLog("SWSA_ACTION\(count)=\(name)")
        status = "action \(count)"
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

extension View {
    func measured(_ name: String) -> some View {
        modifier(Measured(name: name))
    }
}

@main
struct SwiftUISwipeActionsApp: App {
    init() {
#if targetEnvironment(simulator)
        let log = NSTemporaryDirectory() + "ipa-hle-console.log"
        log.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        fixtureLog("SWSA_START")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @ObservedObject private var actions = Actions.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(actions.status)
                .accessibilityIdentifier("swipe.status")

            // Trailing: a destructive and a plain button; leading: a cancel button.
            // No full swipe, so only a tap on a revealed button runs an action.
            List {
                ForEach(0..<4, id: \.self) { index in
                    Text("Row \(index)")
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                        .measured("row.\(index)")
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) { actions.run("delete.\(index)") } label: { Text("Delete") }
                            Button { actions.run("flag.\(index)") } label: { Text("Flag") }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button(role: .cancel) { actions.run("keep.\(index)") } label: { Text("Keep") }
                        }
                }
            }
            .listStyle(.plain)
            .frame(height: 220)
            .measured("list")
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.white)
    }
}
