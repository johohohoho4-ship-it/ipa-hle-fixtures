import SwiftUI
import Darwin

/// One `TVN_` line per event on stdout; the simulator console file is kept by the workflow.
func fixtureLog(_ line: String) {
    let text = line + "\n"
    _ = text.withCString { write(1, $0, strlen($0)) }
}

func typeLine<V>(_ label: String, _ value: V) -> String {
    "TVN_TYPE \(label) \(String(reflecting: type(of: value)))"
}

/// Generic, not `Any`: `MemoryLayout` of an existential would measure the container, not the view.
func layoutLine<V>(_ label: String, _ value: V) -> String {
    let size = MemoryLayout<V>.size
    let stride = MemoryLayout<V>.stride
    let alignment = MemoryLayout<V>.alignment
    return "TVN_LAYOUT \(label) size=\(size) stride=\(stride) alignment=\(alignment)"
}

func insetsText(_ insets: EdgeInsets) -> String {
    String(format: "top=%.1f left=%.1f bottom=%.1f right=%.1f",
           Double(insets.top), Double(insets.leading), Double(insets.bottom), Double(insets.trailing))
}

func geometryLine(_ name: String, _ geo: GeometryProxy) -> String {
    "TVN_GEOM \(name) size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))"
}

@main
struct TabNavigationApp: App {
    init() {
#if targetEnvironment(simulator)
        let log = NSTemporaryDirectory() + "ipa-hle-console.log"
        log.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        fixtureLog("TVN_START")
        measureStaticTypes()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// A stack as a tab (with a `Label` item, as apps write it) and a tab view of two stacks, one
/// bound to a path.
func measureStaticTypes() {
    let tab = NavigationStack {
        Text("r")
    }
    .tabItem { Label("a", systemImage: "house") }
    .tag(0)
    let tabs = TabView(selection: .constant(0)) {
        NavigationStack {
            Text("a")
        }
        .tabItem { Label("a", systemImage: "house") }
        .tag(0)
        NavigationStack(path: .constant([Int]())) {
            Text("b")
        }
        .tabItem { Label("b", systemImage: "books.vertical") }
        .tag(1)
    }
    fixtureLog(typeLine("stacktab", tab))
    fixtureLog(layoutLine("stacktab", tab))
    fixtureLog(typeLine("tabs", tabs))
    fixtureLog(layoutLine("tabs", tabs))
}

/// The first tab's root: a large title and a link with a destination view.
struct HomeRoot: View {
    @Binding var tab: Int
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("Home screen")
                    .accessibilityIdentifier("tvn.home")
                NavigationLink(destination: HomeDetail(tab: $tab)) {
                    Text("Open detail")
                }
                .accessibilityIdentifier("tvn.link.detail")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("home", geo))
            }
        }
        .navigationTitle("Home")
        .onAppear { fixtureLog("TVN_APPEAR home tab=\(tab)") }
        .onDisappear { fixtureLog("TVN_DISAPPEAR home tab=\(tab)") }
    }
}

/// Pushed in the first tab; its button selects the second tab through the binding.
struct HomeDetail: View {
    @Binding var tab: Int
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("Home detail")
                    .accessibilityIdentifier("tvn.detail")
                Button("Show library") {
                    fixtureLog("TVN_ACTION library tab=\(tab)")
                    tab = 1
                }
                .accessibilityIdentifier("tvn.show.library")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("detail", geo))
            }
        }
        .navigationTitle("Detail")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { fixtureLog("TVN_APPEAR detail tab=\(tab)") }
        .onDisappear { fixtureLog("TVN_DISAPPEAR detail tab=\(tab)") }
    }
}

/// The second tab's root, on a stack bound to `path`: a value link.
struct LibraryRoot: View {
    @Binding var path: [Int]
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("Library screen")
                    .accessibilityIdentifier("tvn.library")
                NavigationLink(value: 1) {
                    Text("Open item 1")
                }
                .accessibilityIdentifier("tvn.link.item")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("library", geo))
            }
        }
        .navigationTitle("Library")
        .onAppear { fixtureLog("TVN_APPEAR library count=\(path.count)") }
        .onDisappear { fixtureLog("TVN_DISAPPEAR library count=\(path.count)") }
    }
}

/// A pushed path element in the second tab (inline title).
struct ItemView: View {
    let number: Int
    @Binding var path: [Int]
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Item \(number)")
                .accessibilityIdentifier("tvn.item.\(number)")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog(geometryLine("item.\(number)", geo))
                }
        }
        .navigationTitle("Item \(number)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { fixtureLog("TVN_APPEAR item.\(number) count=\(path.count)") }
        .onDisappear { fixtureLog("TVN_DISAPPEAR item.\(number) count=\(path.count)") }
    }
}

struct ContentView: View {
    @State private var tab = 0
    @State private var path: [Int] = []
    @State private var didMeasure = false

    var body: some View {
        let tabs = TabView(selection: $tab) {
            NavigationStack {
                HomeRoot(tab: $tab)
            }
            .tabItem { Label("Home", systemImage: "house") }
            .tag(0)
            NavigationStack(path: $path) {
                LibraryRoot(path: $path)
                    .navigationDestination(for: Int.self) { number in
                        ItemView(number: number, path: $path)
                    }
            }
            .tabItem { Label("Library", systemImage: "books.vertical") }
            .tag(1)
        }
        return tabs
            .onAppear {
                guard !didMeasure else { return }
                didMeasure = true
                fixtureLog(typeLine("root", tabs))
                fixtureLog(layoutLine("root", tabs))
                fixtureLog("TVN_INITIAL tab=\(tab) count=\(path.count)")
            }
            .onChange(of: tab) { _, newValue in
                fixtureLog("TVN_TAB \(newValue) count=\(path.count)")
            }
    }
}
