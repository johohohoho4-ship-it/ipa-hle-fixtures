import SwiftUI
import Darwin

private func log(_ name: String, _ rect: CGRect) {
    let frame = String(format: "%.2f,%.2f,%.2f,%.2f", rect.minX, rect.minY, rect.width, rect.height)
    let line = "H3R_\(name)=\(frame)\n"
    _ = line.withCString { write(1, $0, strlen($0)) }
}

private struct Measured: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        content.background(GeometryReader { proxy in
            Color.clear.onAppear { log(name, proxy.frame(in: .global)) }
        })
    }
}

private extension View {
    func measured(_ name: String) -> some View { modifier(Measured(name: name)) }
}

private struct EffectGrid: View {
    var body: some View {
        VStack(spacing: 36) {
            Color.red
                .frame(width: 80, height: 24)
                .scaleEffect(1.5)
                .measured("scale.center")
            Color.green
                .frame(width: 80, height: 32)
                .scaleEffect(x: 1.5, y: 0.5, anchor: .topLeading)
                .measured("scale.topLeading")
            Color.blue
                .frame(width: 80, height: 24)
                .visualEffect { effect, proxy in
                    log("offset.proxy", proxy.frame(in: .global))
                    return effect.offset(x: 18, y: 10)
                }
                .measured("offset")
            Color.primary
                .aspectRatio(2, contentMode: .fit)
                .measured("aspect.content")
                .frame(width: 80, height: 16)
                .measured("aspect.slot")
        }
        .frame(width: 240, height: 284)
        .background(Color.white)
        .measured("grid")
    }
}

private struct IsolationGrid: View {
    private func guide(_ name: String) -> some View {
        Color.red.frame(width: 52, height: 16)
            .measured(name)
            .alignmentGuide(.leading) { _ in 24 }
    }

    private func row<Content: View>(_ name: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content().measured(name + ".container")
            Color.blue.frame(width: 60, height: 4).measured(name + ".neighbor")
        }
        .alignmentGuide(.leading) { _ in 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            row("control") { guide("control.inner") }
            row("geometry") { GeometryReader { _ in guide("geometry.inner") }.frame(width: 150, height: 40) }
            row("scroll") { ScrollView { guide("scroll.inner") }.frame(width: 150, height: 48) }
            row("list") { List { guide("list.inner") }.listStyle(.plain).frame(width: 150, height: 84) }
            row("form") { Form { guide("form.inner") }.frame(width: 150, height: 98) }
            row("nav") { NavigationStack { guide("nav.inner") }.frame(width: 150, height: 92) }
            row("tabs") { TabView { guide("tabs.inner") }.frame(width: 150, height: 92) }
        }
        .frame(width: 240, alignment: .leading)
        .measured("isolation")
    }
}

private struct ProbeContent: View {
    @State private var showGuides = false

    var body: some View {
        VStack {
            Button(showGuides ? "Show effects" : "Show guide boundaries") { showGuides.toggle() }
                .accessibilityIdentifier("h3r.switch")
            if showGuides {
                IsolationGrid()
            } else {
                EffectGrid()
            }
        }
    }
}

@main
struct SwiftUIEffectsIsolationApp: App {
    init() {
#if targetEnvironment(simulator)
        let path = NSTemporaryDirectory() + "ipa-hle-console.log"
        path.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
    }

    var body: some Scene {
        WindowGroup { ProbeContent() }
    }
}
