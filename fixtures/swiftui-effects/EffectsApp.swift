import SwiftUI
import Darwin

/// One `SFE_` line per measured view; the simulator console file keeps stdout.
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
            fixtureLog("SFE_\(name)=\(snapshot[name]!)")
        }
        fixtureLog("SFE_DONE")
        done = true
    }
}

/// `visualEffect` runs in the render path; log the proxy frame only once.
final class EffectProbe {
    static let shared = EffectProbe()
    private var seen: Set<String> = []
    private let lock = NSLock()

    func record(_ name: String, _ frame: CGRect) {
        let text = String(format: "%.2f,%.2f,%.2f,%.2f",
                          frame.minX, frame.minY, frame.width, frame.height)
        lock.lock()
        let first = !seen.contains(name)
        if first { seen.insert(name) }
        lock.unlock()
        if first {
            fixtureLog("SFE_\(name)=\(text)")
        }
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
struct SwiftUIEffectsApp: App {
    init() {
#if targetEnvironment(simulator)
        let log = NSTemporaryDirectory() + "ipa-hle-console.log"
        log.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        fixtureLog("SFE_START")
    }

    var body: some Scene {
        WindowGroup {
            EffectsView()
        }
    }
}

struct EffectsView: View {
    @ObservedObject private var log = FrameLog.shared
    @State private var navigationTitleValue = "Initial"

    var body: some View {
        NavigationStack {
            GeometryReader { screen in
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                Text(log.done ? "SFE_DONE" : "running")
                    .font(.caption2)
                    .accessibilityIdentifier("effects.status")

                VStack(alignment: .leading, spacing: 2) {
                    Text("aspectRatio(2, .fit/.fill) in 300x100 und 100x300")
                        .font(.caption2)
                    Color.red
                        .aspectRatio(2, contentMode: .fit)
                        .measured("aspect.fit.wide")
                        .frame(width: 300, height: 100)
                        .measured("aspect.fit.wide.slot")
                        .border(Color.black)
                    Color.green
                        .aspectRatio(2, contentMode: .fill)
                        .measured("aspect.fill.wide")
                        .frame(width: 300, height: 100)
                        .clipped()
                        .measured("aspect.fill.wide.slot")
                        .border(Color.black)
                    Color.blue
                        .aspectRatio(2, contentMode: .fit)
                        .measured("aspect.fit.tall")
                        .frame(width: 100, height: 300)
                        .measured("aspect.fit.tall.slot")
                        .border(Color.black)
                    Color.orange
                        .aspectRatio(2, contentMode: .fill)
                        .measured("aspect.fill.tall")
                        .frame(width: 100, height: 300)
                        .clipped()
                        .measured("aspect.fill.tall.slot")
                        .border(Color.black)
                    Image(systemName: "photo")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .measured("aspect.image.fit")
                        .frame(width: 100, height: 100)
                        .measured("aspect.image.fit.slot")
                        .border(Color.black)
                    Color.gray
                        .aspectRatio(contentMode: .fit)
                        .measured("aspect.color.fit")
                        .frame(width: 100, height: 100)
                        .measured("aspect.color.fit.slot")
                        .border(Color.black)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("scaleEffect, Layout unverändert?")
                        .font(.caption2)
                    HStack(spacing: 8) {
                        Color.purple
                            .frame(width: 120, height: 40)
                            .scaleEffect(1.5)
                            .measured("scale.uniform")
                            .border(Color.black)
                        Color.teal
                            .frame(width: 120, height: 40)
                            .scaleEffect(x: 2, y: 0.5, anchor: .topLeading)
                            .measured("scale.xy")
                            .border(Color.black)
                    }
                    Text("Zeile nach den Skalierungen")
                        .font(.caption2)
                        .measured("scale.neighbor")
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("visualEffect: Proxy-Rahmen und Layout")
                        .font(.caption2)
                    Color.brown
                        .frame(width: 120, height: 40)
                        .visualEffect { content, proxy in
                            EffectProbe.shared.record("visualEffect.proxy",
                                                      proxy.frame(in: .global))
                            return content.offset(x: 12, y: 8)
                        }
                        .measured("visualEffect.layout")
                        .border(Color.black)
                }

                Text("Titel: \(navigationTitleValue)")
                    .font(.caption2)
                    .measured("nav.body")
                    }
                    .padding(12)
                    .frame(width: screen.size.width, alignment: .topLeading)
                }
            }
            .navigationTitle($navigationTitleValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Rename") {
                        navigationTitleValue = "Changed"
                    }
                    .accessibilityIdentifier("effects.rename")
                }
            }
            .onChange(of: navigationTitleValue) { value in
                fixtureLog("SFE_nav.title=\(value)")
            }
            .measured("root")
        }
    }
}
