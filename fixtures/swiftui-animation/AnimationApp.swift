import SwiftUI
import Darwin

private func log(_ line: String) {
    let text = line + "\n"
    text.withCString { _ = write(1, $0, strlen($0)) }
}

@main struct AnimationFixture: App {
    init() {
#if targetEnvironment(simulator)
        let path = NSTemporaryDirectory() + "ipa-hle-console.log"
        path.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        log("H8_START")
    }

    var body: some Scene {
        WindowGroup { Probe() }
    }
}

private struct Probe: View {
    @State private var explicit = false
    @State private var implicit = false
    @State private var visible = true

    var body: some View {
        VStack(spacing: 16) {
            Button("Explicit") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation(.linear(duration: 2.0)) { explicit = true }
                    log("H8_EXPLICIT")
                }
            }.accessibilityIdentifier("h8.explicit")
            Color.red.frame(width: 32, height: 32).offset(x: explicit ? 96 : -96)
            Button("Implicit") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    implicit = true
                    log("H8_IMPLICIT")
                }
            }.accessibilityIdentifier("h8.implicit")
            Color.blue.frame(width: 32, height: 32).offset(x: implicit ? 96 : -96)
                .animation(.linear(duration: 2.0), value: implicit)
            Button("Transition") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation(.linear(duration: 2.0)) { visible.toggle() }
                    log("H8_TRANSITION")
                }
            }.accessibilityIdentifier("h8.transition")
            ZStack {
                Color.white.frame(width: 32, height: 32)
                if visible {
                    Color.green.frame(width: 32, height: 32).transition(AnyTransition.opacity)
                }
            }
            Text(explicit && implicit && !visible ? "done" : "ready")
                .accessibilityIdentifier("h8.status")
        }
    }
}
