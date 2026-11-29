import SwiftUI
import Darwin

/// One `TVE_` line per event on stdout; the simulator console file is kept by the workflow.
func fixtureLog(_ line: String) {
    let text = line + "\n"
    _ = text.withCString { write(1, $0, strlen($0)) }
}

func typeLine<V>(_ label: String, _ value: V) -> String {
    "TVE_TYPE \(label) \(String(reflecting: type(of: value)))"
}

/// Generic, not `Any`: `MemoryLayout` of an existential would measure the container, not the view.
func layoutLine<V>(_ label: String, _ value: V) -> String {
    let size = MemoryLayout<V>.size
    let stride = MemoryLayout<V>.stride
    let alignment = MemoryLayout<V>.alignment
    return "TVE_LAYOUT \(label) size=\(size) stride=\(stride) alignment=\(alignment)"
}

func insetsText(_ insets: EdgeInsets) -> String {
    String(format: "top=%.1f left=%.1f bottom=%.1f right=%.1f",
           Double(insets.top), Double(insets.leading), Double(insets.bottom), Double(insets.trailing))
}

func geometryLine(_ name: String, _ geo: GeometryProxy) -> String {
    "TVE_GEOM \(name) size=\(Int(geo.size.width))x\(Int(geo.size.height)) insets=\(insetsText(geo.safeAreaInsets))"
}

/// A custom `Hashable` path element whose equality ignores `note`. Two values with the same `id`
/// but different `note` bytes are equal and hash the same; byte equality would call them different.
struct EdgeRoute: Hashable {
    let id: Int
    let note: String

    static func == (lhs: EdgeRoute, rhs: EdgeRoute) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    var description: String { "\(id):\(note)" }
}

func pathText(_ path: [EdgeRoute]) -> String {
    path.map(\.description).joined(separator: ",")
}

@main
struct TabEdgesApp: App {
    init() {
#if targetEnvironment(simulator)
        let log = NSTemporaryDirectory() + "ipa-hle-console.log"
        log.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        fixtureLog("TVE_START")
        measureStaticTypes()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// A stack as a tab and a tab view of four stacks; one was two items, four are the measured edge.
func measureStaticTypes() {
    let tab = NavigationStack {
        Text("r")
    }
    .tabItem { Label("a", systemImage: "house") }
    .tag(0)
    let tabs = TabView(selection: .constant(0)) {
        NavigationStack { Text("a") }
            .tabItem { Label("a", systemImage: "house") }
            .tag(0)
        NavigationStack(path: .constant([Int]())) { Text("b") }
            .tabItem { Label("b", systemImage: "books.vertical") }
            .tag(1)
        NavigationStack { Text("c") }
            .tabItem { Label("c", systemImage: "info.circle") }
            .tag(2)
        NavigationStack { Text("d") }
            .tabItem { Label("d", systemImage: "slider.horizontal.3") }
            .tag(3)
    }
    fixtureLog(typeLine("stacktab", tab))
    fixtureLog(layoutLine("stacktab", tab))
    fixtureLog(typeLine("tabs", tabs))
    fixtureLog(layoutLine("tabs", tabs))
}

/// A subtree below the Home root that is hidden while it is not inserted.
struct HomeHidden: View {
    var body: some View {
        Text("Hidden home")
            .accessibilityIdentifier("tve.hidden.home")
            .onAppear { fixtureLog("TVE_APPEAR hidden.home") }
            .onDisappear { fixtureLog("TVE_DISAPPEAR hidden.home") }
    }
}

/// The first tab's root: a link, the hidden-subtree switch and the custom-path switch.
struct HomeRoot: View {
    @Binding var tab: Int
    @Binding var showHidden: Bool
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("Home screen")
                    .accessibilityIdentifier("tve.home")
                NavigationLink(destination: HomeDetail(tab: $tab)) {
                    Text("Open detail")
                }
                .accessibilityIdentifier("tve.link.detail")
                Button(showHidden ? "Hide subtree" : "Show subtree") {
                    showHidden.toggle()
                }
                .accessibilityIdentifier("tve.toggle.hidden")
                if showHidden {
                    HomeHidden()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("home", geo))
            }
        }
        .navigationTitle("Home")
        .onAppear { fixtureLog("TVE_APPEAR home tab=\(tab)") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR home tab=\(tab)") }
    }
}

/// Pushed in the first tab; its link pushes one more level.
struct HomeDetail: View {
    @Binding var tab: Int
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("Home detail")
                    .accessibilityIdentifier("tve.detail")
                NavigationLink(destination: HomeDeep(tab: $tab)) {
                    Text("Open deep")
                }
                .accessibilityIdentifier("tve.link.deep")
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
        .onAppear { fixtureLog("TVE_APPEAR detail tab=\(tab)") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR detail tab=\(tab)") }
    }
}

/// The second level in the first tab; a tab reselect from here is the multi-level probe.
struct HomeDeep: View {
    @Binding var tab: Int
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            Text("Home deep")
                .accessibilityIdentifier("tve.deep")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog(geometryLine("deep", geo))
                }
        }
        .navigationTitle("Deep")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { fixtureLog("TVE_APPEAR deep tab=\(tab)") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR deep tab=\(tab)") }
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
                    .accessibilityIdentifier("tve.library")
                NavigationLink(value: 1) {
                    Text("Open item 1")
                }
                .accessibilityIdentifier("tve.link.item")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("library", geo))
            }
        }
        .navigationTitle("Library")
        .onAppear { fixtureLog("TVE_APPEAR library count=\(path.count)") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR library count=\(path.count)") }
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
                .accessibilityIdentifier("tve.item.\(number)")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear {
                    guard !reported else { return }
                    reported = true
                    fixtureLog(geometryLine("item.\(number)", geo))
                }
        }
        .navigationTitle("Item \(number)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { fixtureLog("TVE_APPEAR item.\(number) count=\(path.count)") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR item.\(number) count=\(path.count)") }
    }
}

/// The third tab: its nested stack must stay silent while the tab is not selected.
struct AboutRoot: View {
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("About screen")
                    .accessibilityIdentifier("tve.about")
                NavigationStack {
                    AboutChild()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("about", geo))
            }
        }
        .navigationTitle("About")
        .onAppear { fixtureLog("TVE_APPEAR about") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR about") }
    }
}

/// A hidden tab subtree; native should only call it once About is selected.
struct AboutChild: View {
    var body: some View {
        Text("About child")
            .accessibilityIdentifier("tve.about.child")
            .onAppear { fixtureLog("TVE_APPEAR about.child") }
            .onDisappear { fixtureLog("TVE_DISAPPEAR about.child") }
    }
}

/// The fourth tab stays in the tab bar; its content switches to the custom path stack only after
/// the explicit enable tap, so a hidden tab keeps a stable tab item.
struct CustomTab: View {
    @Binding var customEnabled: Bool
    @Binding var path: [EdgeRoute]

    var body: some View {
        if customEnabled {
            CustomRoot(path: $path)
                .navigationDestination(for: EdgeRoute.self) { route in
                    CustomRouteView(route: route, path: $path)
                }
        } else {
            VStack(spacing: 16) {
                Text("Custom disabled")
                    .accessibilityIdentifier("tve.custom.disabled")
                Button("Enable custom path") {
                    fixtureLog("TVE_ACTION enable")
                    customEnabled = true
                }
                .accessibilityIdentifier("tve.enable.custom")
            }
        }
    }
}

/// The fourth tab: a custom `Hashable` path whose equality ignores the note.
struct CustomRoot: View {
    @Binding var path: [EdgeRoute]
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("Custom screen")
                    .accessibilityIdentifier("tve.custom")
                NavigationLink(value: EdgeRoute(id: 1, note: "A")) {
                    Text("Open A")
                }
                .accessibilityIdentifier("tve.link.a")
                Button("Append equal") {
                    fixtureLog("TVE_ACTION append count=\(path.count)")
                    path.append(EdgeRoute(id: 1, note: "B"))
                }
                .accessibilityIdentifier("tve.append.equal")
                Button("Replace equal") {
                    fixtureLog("TVE_ACTION replace count=\(path.count)")
                    path = [EdgeRoute(id: 1, note: "B")]
                }
                .accessibilityIdentifier("tve.replace.equal")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("custom", geo))
            }
        }
        .navigationTitle("Custom")
        .onAppear { fixtureLog("TVE_APPEAR custom count=\(path.count)") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR custom count=\(path.count)") }
        .onChange(of: path) { _, newValue in
            fixtureLog("TVE_CUSTOM_CHANGE \(pathText(newValue)) count=\(newValue.count)")
        }
    }
}

/// A pushed custom path element, logging the note so byte equality and value equality differ.
struct CustomRouteView: View {
    let route: EdgeRoute
    @Binding var path: [EdgeRoute]
    @State private var reported = false

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 16) {
                Text("Route \(route.id)")
                    .accessibilityIdentifier("tve.route.\(route.id)")
                Button("Append equal") {
                    fixtureLog("TVE_ACTION append count=\(path.count)")
                    path.append(EdgeRoute(id: 1, note: "B"))
                }
                .accessibilityIdentifier("tve.append.equal")
                Button("Replace equal") {
                    fixtureLog("TVE_ACTION replace count=\(path.count)")
                    path = [EdgeRoute(id: 1, note: "B")]
                }
                .accessibilityIdentifier("tve.replace.equal")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                guard !reported else { return }
                reported = true
                fixtureLog(geometryLine("route.\(route.id)", geo))
            }
        }
        .navigationTitle("Route \(route.id)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { fixtureLog("TVE_APPEAR route.\(route.id) note=\(route.note)") }
        .onDisappear { fixtureLog("TVE_DISAPPEAR route.\(route.id) note=\(route.note)") }
    }
}

struct ContentView: View {
    @State private var tab = 0
    @State private var path: [Int] = []
    @State private var customPath: [EdgeRoute] = []
    @State private var customEnabled = false
    @State private var showHidden = false
    @State private var didMeasure = false

    var body: some View {
        let tabs = TabView(selection: $tab) {
            NavigationStack {
                HomeRoot(tab: $tab, showHidden: $showHidden)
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
            NavigationStack {
                AboutRoot()
            }
            .tabItem { Label("About", systemImage: "info.circle") }
            .tag(2)
            NavigationStack {
                CustomTab(customEnabled: $customEnabled, path: $customPath)
            }
            .tabItem { Label("Custom", systemImage: "slider.horizontal.3") }
            .tag(3)
        }
        return tabs
            .onAppear {
                guard !didMeasure else { return }
                didMeasure = true
                fixtureLog(typeLine("root", tabs))
                fixtureLog(layoutLine("root", tabs))
                fixtureLog("TVE_INITIAL tab=\(tab) count=\(path.count)")
            }
            .onChange(of: tab) { _, newValue in
                fixtureLog("TVE_TAB \(newValue) count=\(path.count)")
            }
    }
}
