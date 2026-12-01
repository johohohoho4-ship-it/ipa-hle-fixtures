import SwiftUI
import Darwin

/// One `TAB_` line per event on stdout; the simulator console file is kept by the workflow.
func fixtureLog(_ line: String) {
    let text = line + "\n"
    _ = text.withCString { write(1, $0, strlen($0)) }
}

func typeLine<V>(_ label: String, _ value: V) -> String {
    "TAB_TYPE \(label) \(String(reflecting: type(of: value)))"
}

/// Generic, not `Any`: `MemoryLayout` of an existential would measure the container, not the view.
func layoutLine<V>(_ label: String, _ value: V) -> String {
    let size = MemoryLayout<V>.size
    let stride = MemoryLayout<V>.stride
    let alignment = MemoryLayout<V>.alignment
    return "TAB_LAYOUT \(label) size=\(size) stride=\(stride) alignment=\(alignment)"
}

func insetsText(_ insets: EdgeInsets) -> String {
    String(format: "top=%.1f left=%.1f bottom=%.1f right=%.1f",
           Double(insets.top), Double(insets.leading), Double(insets.bottom), Double(insets.trailing))
}

@main
struct TabViewApp: App {
    init() {
#if targetEnvironment(simulator)
        let log = NSTemporaryDirectory() + "ipa-hle-console.log"
        log.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        fixtureLog("TAB_START")
        measureStaticTypes()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// The shapes ExpenseTracker hands to `UIHostingController.rootView:` (2-tab bound) plus
/// 3-tab bound and 3-tab unbound (`TabView(content:)`) shapes.
func measureStaticTypes() {
    let tabItem = Text("x").tabItem {
        VStack {
            Text("x")
            Image(systemName: "star")
        }
    }
    let tag = Text("x").tag(0)
    let whole = TabView(selection: .constant(0)) {
        Text("a").tabItem { Text("a") }.tag(0)
        Text("b").tabItem { Text("b") }.tag(1)
    }
    let whole3 = TabView(selection: .constant(0)) {
        Text("a").tabItem { Text("a") }.tag(0)
        Text("b").tabItem { Text("b") }.tag(1)
        Text("c").tabItem { Text("c") }.tag(2)
    }
    let unbound = TabView {
        Text("a").tabItem { Text("a") }
        Text("b").tabItem { Text("b") }
        Text("c").tabItem { Text("c") }
    }
    fixtureLog(typeLine("tabitem", tabItem))
    fixtureLog(layoutLine("tabitem", tabItem))
    fixtureLog(typeLine("tag", tag))
    fixtureLog(layoutLine("tag", tag))
    fixtureLog(typeLine("tabview", whole))
    fixtureLog(layoutLine("tabview", whole))
    fixtureLog(typeLine("tabview3", whole3))
    fixtureLog(layoutLine("tabview3", whole3))
    fixtureLog(typeLine("tabview_unbound", unbound))
    fixtureLog(layoutLine("tabview_unbound", unbound))
}

/// Reflected types and layouts of `View.badge` overloads (run only in the Badge mode so the
/// bound/unbound HLE path stays strictly Exit 0 without implementing `View.badge`).
func measureBadgeTypes() {
    let badgeInt = Text("x").badge(3)
    let badgeKey = Text("x").badge("New")
    let badgeText: String? = "Hi"
    let badgeStr = Text("x").badge(badgeText)
    let badgeTabItem = Text("x").tabItem { Text("x") }.badge(3)
    fixtureLog(typeLine("badge_int", badgeInt))
    fixtureLog(layoutLine("badge_int", badgeInt))
    fixtureLog(typeLine("badge_key", badgeKey))
    fixtureLog(layoutLine("badge_key", badgeKey))
    fixtureLog(typeLine("badge_str", badgeStr))
    fixtureLog(layoutLine("badge_str", badgeStr))
    fixtureLog(typeLine("badge_tabitem", badgeTabItem))
    fixtureLog(layoutLine("badge_tabitem", badgeTabItem))
}

struct TabOne: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("One")
                .accessibilityIdentifier("tab.one")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_GEOM one size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_APPEAR one") }
    }
}

struct TabTwo: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Two")
                .accessibilityIdentifier("tab.two")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_GEOM two size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_APPEAR two") }
    }
}

struct TabThree: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Three")
                .accessibilityIdentifier("tab.three")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_GEOM three size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_APPEAR three") }
    }
}

struct BoundTabsView: View {
    @Binding var selection: Int
    @State private var didMeasure = false

    var body: some View {
        let tab = TabView(selection: $selection) {
            TabOne()
                .tabItem {
                    VStack {
                        Text("One")
                        Image(systemName: "1.circle")
                    }
                }
                .tag(0)
            TabTwo()
                .tabItem {
                    VStack {
                        Text("Two")
                        Image(systemName: "2.circle")
                    }
                }
                .tag(1)
            TabThree()
                .tabItem {
                    VStack {
                        Text("Three")
                        Image(systemName: "3.circle")
                    }
                }
                .tag(2)
        }
        return tab
            .onAppear {
                guard !didMeasure else { return }
                didMeasure = true
                fixtureLog(typeLine("root", tab))
                fixtureLog(layoutLine("root", tab))
                fixtureLog("TAB_INITIAL selection=\(selection)")
            }
            .onChange(of: selection) { _oldValue, newValue in
                fixtureLog("TAB_SELECTION \(newValue)")
            }
    }
}

struct UnboundTabA: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Alpha")
                .accessibilityIdentifier("tab.unbound.a")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_UNBOUND_GEOM a size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_UNBOUND_APPEAR a") }
    }
}

struct UnboundTabB: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Beta")
                .accessibilityIdentifier("tab.unbound.b")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_UNBOUND_GEOM b size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_UNBOUND_APPEAR b") }
    }
}

struct UnboundTabC: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Gamma")
                .accessibilityIdentifier("tab.unbound.c")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_UNBOUND_GEOM c size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_UNBOUND_APPEAR c") }
    }
}

/// Three-tab `TabView(content:)` without a `selection:` binding or `.tag(_:)`.
struct UnboundTabsView: View {
    @State private var didMeasure = false

    var body: some View {
        let tab = TabView {
            UnboundTabA()
                .tabItem {
                    VStack {
                        Text("Alpha")
                        Image(systemName: "a.circle")
                    }
                }
            UnboundTabB()
                .tabItem {
                    VStack {
                        Text("Beta")
                        Image(systemName: "b.circle")
                    }
                }
            UnboundTabC()
                .tabItem {
                    VStack {
                        Text("Gamma")
                        Image(systemName: "c.circle")
                    }
                }
        }
        return tab
            .onAppear {
                guard !didMeasure else { return }
                didMeasure = true
                fixtureLog(typeLine("unbound_root", tab))
                fixtureLog(layoutLine("unbound_root", tab))
                fixtureLog("TAB_UNBOUND_INITIAL")
            }
    }
}

struct BadgeTabOne: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Inbox")
                .accessibilityIdentifier("tab.badge.one")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_BADGE_GEOM one size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_BADGE_APPEAR one") }
    }
}

struct BadgeTabTwo: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Alerts")
                .accessibilityIdentifier("tab.badge.two")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_BADGE_GEOM two size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear { fixtureLog("TAB_BADGE_APPEAR two") }
    }
}

struct BadgeTabThree: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Zero")
                .accessibilityIdentifier("tab.badge.three")
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog("TAB_BADGE_GEOM three size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))")
                }
        }
        .onAppear {
            fixtureLog("TAB_BADGE_APPEAR three")
            fixtureLog("TAB_DONE")
        }
    }
}

/// Three-tab `TabView` with integer (`3`), string (`"New"`) and zero (`0`) badges.
struct BadgedTabsView: View {
    @State private var didMeasure = false

    var body: some View {
        let tab = TabView {
            BadgeTabOne()
                .tabItem {
                    VStack {
                        Text("Inbox")
                        Image(systemName: "tray")
                    }
                }
                .badge(3)
            BadgeTabTwo()
                .tabItem {
                    VStack {
                        Text("Alerts")
                        Image(systemName: "bell")
                    }
                }
                .badge("New")
            BadgeTabThree()
                .tabItem {
                    VStack {
                        Text("Zero")
                        Image(systemName: "0.circle")
                    }
                }
                .badge(0)
        }
        return tab
            .onAppear {
                guard !didMeasure else { return }
                didMeasure = true
                measureBadgeTypes()
                fixtureLog(typeLine("badge_root", tab))
                fixtureLog(layoutLine("badge_root", tab))
                fixtureLog("TAB_BADGE_INITIAL")
            }
    }
}

struct ContentView: View {
    @State private var selection = 0
    @State private var mode = 0

    var body: some View {
        ZStack {
            if mode == 0 {
                BoundTabsView(selection: $selection)
            } else if mode == 1 {
                UnboundTabsView()
            } else {
                BadgedTabsView()
            }
        }
        .overlay(alignment: .top) {
            VStack(spacing: 4) {
                Text("TAB_SELECTION \(selection)")
                    .accessibilityIdentifier("tab.status")
                HStack(spacing: 12) {
                    Button("Unbound") {
                        fixtureLog("TAB_MODE unbound")
                        mode = 1
                    }
                    .accessibilityIdentifier("tab.mode.unbound")
                    Button("Badge") {
                        fixtureLog("TAB_MODE badge")
                        mode = 2
                    }
                    .accessibilityIdentifier("tab.mode.badge")
                }
            }
            .padding(4)
        }
    }
}
