import SwiftUI
import UIKit
import Darwin

/// One `SHC_` line per measured view or action call; the simulator console file
/// keeps stdout. The revealed buttons are measured by the UI test (XCUIElement
/// frames), so the app itself needs nothing but SwiftUI and UIKit.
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
            fixtureLog("SHC_\(name)=\(text(snapshot[name]!))")
        }
        fixtureLog("SHC_DONE")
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
        fixtureLog("SHC_ACTION\(count)=\(name)")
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

/// A plain List with the measured swipe actions, as in the swipe fixture.
struct Rows: View {
    let prefix: String
    var count: Int = 4
    @ObservedObject var actions = Actions.shared

    var body: some View {
        List {
            ForEach(0..<count, id: \.self) { index in
                Text("\(prefix) \(index)")
                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                    .measured("\(prefix.lowercased()).row.\(index)")
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) { actions.run("delete.\(prefix.lowercased()).\(index)") } label: { Text("Delete") }
                        Button { actions.run("flag.\(prefix.lowercased()).\(index)") } label: { Text("Flag") }
                    }
            }
        }
        .listStyle(.plain)
        .measured("\(prefix.lowercased()).list")
    }
}

/// The hosted controller's root: the status line and the List below it.
struct HostedRoot: View {
    @ObservedObject var actions = Actions.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(actions.status)
                .accessibilityIdentifier("shc.status")
            Rows(prefix: "Hosted")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.white)
    }
}

/// The clipped controller's root: only the List, which is taller than its clip.
struct ClipRoot: View {
    var body: some View {
        Rows(prefix: "Clip")
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.white)
    }
}

/// A List cut by its own frame, not by an outer clip: row 1 shows 18 of 44 points.
struct CutRoot: View {
    var body: some View {
        Rows(prefix: "Cut", count: 2)
            .frame(height: 62, alignment: .top)
    }
}

/// A List inside a SwiftUI `ScrollView` (nested scrolling).
struct NestedScrollRoot: View {
    var body: some View {
        ScrollView {
            Rows(prefix: "NestedS", count: 2)
                .frame(height: 88)
        }
        .measured("nesteds.scroll")
    }
}

/// A List whose hosting view sits in a UIKit `UIScrollView` (nested scrolling).
struct NestedUIKitRoot: View {
    var body: some View {
        Rows(prefix: "NestedUI", count: 2)
            .frame(height: 88, alignment: .top)
    }
}

/// A List in two stacked vertical SwiftUI `ScrollView`s (nested scrolling).
struct StackedRoot: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        Rows(prefix: "Stack", count: 2)
                            .frame(height: 88)
                        Color.clear.frame(height: 160)
                    }
                }
                .frame(height: 120)
                .measured("stacked.inner")
                Color.clear.frame(height: 120)
            }
        }
        .frame(height: 200)
        .measured("stacked.outer")
    }
}

/// The opt-in probe for the last two H6 questions: a wide row with two buttons
/// (120-point drag) and a List in stacked vertical `ScrollView`s. It is isolated
/// from the swipe fixture and only shown when `IPA_HLE_H6_WIDE_STACKED` is set.
struct WideStackedRoot: View {
    @ObservedObject var actions = Actions.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(actions.status)
                .accessibilityIdentifier("shc.probe.status")
            Rows(prefix: "Wide", count: 2)
                .frame(height: 104)
            StackedRoot()
            Spacer(minLength: 0)
        }
        .background(Color.white)
    }
}

final class ViewController: UIViewController {
    private let hosted = UIHostingController(rootView: HostedRoot())
    private let clipped = UIHostingController(rootView: ClipRoot())
    private let cut = UIHostingController(rootView: CutRoot())
    private let nestedScroll = UIHostingController(rootView: NestedScrollRoot())
    private let nestedUIKit = UIHostingController(rootView: NestedUIKitRoot())
    private let nestedScrollUIKit = UIScrollView()
    private let clip = UIView()
    private let beside = UIButton(type: .system)
    private let below = UIButton(type: .system)
    private var besideTaps = 0
    private var belowTaps = 0
    private var didRun = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        addChild(hosted)
        hosted.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hosted.view)
        hosted.didMove(toParent: self)

        beside.setTitle("UIKit beside", for: .normal)
        beside.accessibilityIdentifier = "shc.uikit.beside"
        beside.addTarget(self, action: #selector(tapBeside), for: .touchUpInside)
        beside.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(beside)

        clip.backgroundColor = .white
        clip.clipsToBounds = true
        clip.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(clip)

        addChild(clipped)
        clipped.view.frame = CGRect(x: 0, y: 0, width: 361, height: 220)
        clip.addSubview(clipped.view)
        clipped.didMove(toParent: self)

        below.setTitle("UIKit below", for: .normal)
        below.accessibilityIdentifier = "shc.uikit.below"
        below.addTarget(self, action: #selector(tapBelow), for: .touchUpInside)
        below.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(below)

        addChild(cut)
        cut.view.translatesAutoresizingMaskIntoConstraints = false
        cut.view.accessibilityIdentifier = "shc.cut"
        view.addSubview(cut.view)
        cut.didMove(toParent: self)

        addChild(nestedScroll)
        nestedScroll.view.translatesAutoresizingMaskIntoConstraints = false
        nestedScroll.view.accessibilityIdentifier = "shc.nesteds"
        view.addSubview(nestedScroll.view)
        nestedScroll.didMove(toParent: self)

        nestedScrollUIKit.backgroundColor = .white
        nestedScrollUIKit.clipsToBounds = true
        nestedScrollUIKit.accessibilityIdentifier = "shc.nestedui"
        nestedScrollUIKit.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(nestedScrollUIKit)

        addChild(nestedUIKit)
        nestedUIKit.view.frame = CGRect(x: 0, y: 0, width: nestedScrollUIKit.bounds.width, height: 120)
        nestedScrollUIKit.addSubview(nestedUIKit.view)
        nestedUIKit.didMove(toParent: self)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            hosted.view.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 16),
            hosted.view.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -16),
            hosted.view.topAnchor.constraint(equalTo: safe.topAnchor, constant: 60),
            hosted.view.heightAnchor.constraint(equalToConstant: 280),
            beside.leadingAnchor.constraint(equalTo: hosted.view.leadingAnchor),
            beside.topAnchor.constraint(equalTo: hosted.view.bottomAnchor, constant: 16),
            beside.widthAnchor.constraint(equalToConstant: 180),
            beside.heightAnchor.constraint(equalToConstant: 44),
            clip.leadingAnchor.constraint(equalTo: hosted.view.leadingAnchor),
            clip.trailingAnchor.constraint(equalTo: hosted.view.trailingAnchor),
            clip.topAnchor.constraint(equalTo: beside.bottomAnchor, constant: 16),
            clip.heightAnchor.constraint(equalToConstant: 120),
            below.leadingAnchor.constraint(equalTo: hosted.view.leadingAnchor),
            below.trailingAnchor.constraint(equalTo: clip.trailingAnchor),
            below.topAnchor.constraint(equalTo: clip.bottomAnchor, constant: 2),
            below.heightAnchor.constraint(equalToConstant: 44),
            cut.view.leadingAnchor.constraint(equalTo: hosted.view.leadingAnchor),
            cut.view.topAnchor.constraint(equalTo: below.bottomAnchor, constant: 10),
            cut.view.widthAnchor.constraint(equalToConstant: 170),
            cut.view.heightAnchor.constraint(equalToConstant: 62),
            nestedScroll.view.leadingAnchor.constraint(equalTo: cut.view.trailingAnchor, constant: 23),
            nestedScroll.view.topAnchor.constraint(equalTo: cut.view.topAnchor),
            nestedScroll.view.widthAnchor.constraint(equalToConstant: 168),
            nestedScroll.view.heightAnchor.constraint(equalToConstant: 62),
            nestedScrollUIKit.leadingAnchor.constraint(equalTo: hosted.view.leadingAnchor),
            nestedScrollUIKit.topAnchor.constraint(equalTo: cut.view.bottomAnchor, constant: 12),
            nestedScrollUIKit.widthAnchor.constraint(equalTo: hosted.view.widthAnchor),
            nestedScrollUIKit.heightAnchor.constraint(equalToConstant: 86),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        clipped.view.frame = CGRect(x: 0, y: 0, width: clip.bounds.width, height: 220)
        // The nested host and its scrolling content follow the scroll view's bounds; a fixed
        // 361 points (the 393-point iPhone 16) would leave 3 points of sideways scrolling in the
        // HLE's 390-point profile, which no run measured.
        nestedUIKit.view.frame = CGRect(x: 0, y: 0, width: nestedScrollUIKit.bounds.width, height: 120)
        nestedScrollUIKit.contentSize = CGSize(width: nestedScrollUIKit.bounds.width, height: 160)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didRun else { return }
        didRun = true
        view.layoutIfNeeded()
        shcLine("SHC_LAYOUT hosted=\(frameText(hosted.view)) beside=\(frameText(beside))")
        shcLine("SHC_LAYOUT clip=\(frameText(clip)) clipped=\(frameText(clipped.view)) below=\(frameText(below))")
    }

    private func shcLine(_ text: String) {
        fixtureLog(text)
    }

    private func frameText(_ view: UIView) -> String {
        let frame = view.convert(view.bounds, to: nil)
        return String(format: "%.2f,%.2f,%.2f,%.2f",
                      Double(frame.origin.x), Double(frame.origin.y),
                      Double(frame.size.width), Double(frame.size.height))
    }

    @objc private func tapBeside() {
        besideTaps += 1
        beside.setTitle("UIKit beside \(besideTaps)", for: .normal)
        shcLine("SHC_UIKIT1=beside.\(besideTaps)")
    }

    @objc private func tapBelow() {
        belowTaps += 1
        below.setTitle("UIKit below \(belowTaps)", for: .normal)
        shcLine("SHC_UIKIT2=below.\(belowTaps)")
    }
}

/// A kept proxy and a count of calls to the GeometryReader's content closure.
/// Recording either leaves the reader's observed revision unchanged.
final class GlobalMoveSample: ObservableObject {
    @Published var revision = 0
    private(set) var first: GeometryProxy?
    private(set) var latest = CGRect.zero
    private(set) var calls = 0

    func record(_ proxy: GeometryProxy) {
        if first == nil { first = proxy }
        latest = proxy.frame(in: .global)
        calls += 1
    }
}

struct GlobalMoveRoot: View {
    @ObservedObject var sample: GlobalMoveSample

    var body: some View {
        let revision = sample.revision
        return GeometryReader { proxy in
            sample.record(proxy)
            return Text("Geometry \(revision)")
        }
    }
}

/// An opt-in probe, isolated from the swipe fixture. Shift one UIKit frame at a
/// time after the first layout, then invalidate SwiftUI explicitly in a separate step.
final class GlobalMoveController: UIViewController {
    private let sample = GlobalMoveSample()
    private lazy var hosted = UIHostingController(rootView: GlobalMoveRoot(sample: sample))
    private let parentView = UIView(frame: CGRect(x: 36, y: 112, width: 240, height: 216))
    private let status = UILabel(frame: CGRect(x: 24, y: 68, width: 280, height: 28))
    private let phases = ["before", "host", "host-state", "parent", "parent-state", "window", "window-state"]
    private var lines: [String] = []
    private var originalSize = CGSize.zero
    private var originalInsets = UIEdgeInsets.zero
    private var started = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        status.text = "running"
        status.accessibilityIdentifier = "shc.global.result"
        view.addSubview(status)
        view.addSubview(parentView)

        addChild(hosted)
        hosted.view.frame = CGRect(x: 12, y: 16, width: 184, height: 96)
        parentView.addSubview(hosted.view)
        hosted.didMove(toParent: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !started else { return }
        started = true
        schedule(0)
    }

    private func schedule(_ stage: Int) {
        // Separate the mutation and observation by a main-queue turn with time
        // for UIKit and SwiftUI to finish their scheduled layout.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.advance(stage) }
    }

    private func advance(_ stage: Int) {
        guard let window = view.window, let first = sample.first else {
            status.text = "missing window or proxy"
            return
        }
        let host = hosted.view!
        if stage == 0 {
            originalSize = host.bounds.size
            originalInsets = host.safeAreaInsets
        }
        let insets = host.safeAreaInsets
        let same = host.bounds.size == originalSize && insets == originalInsets ? 1 : 0
        let windowFrame = text(window.frame)
        let windowView: UIView? = window
        let hostInWindow = text(host.convert(host.bounds, to: windowView))
        let saved = text(first.frame(in: .global))
        let latest = text(sample.latest)
        let insetText = String(format: "%.2f,%.2f,%.2f,%.2f", insets.top, insets.left, insets.bottom, insets.right)
        let line = "SHCG_\(phases[stage]) host=\(hostInWindow) window=\(windowFrame) safe=\(insetText) same=\(same) saved=\(saved) latest=\(latest) calls=\(sample.calls) revision=\(sample.revision)"
        lines.append(line)
        fixtureLog(line)

        switch stage {
        case 0:
            host.frame = host.frame.offsetBy(dx: 14, dy: 20)
        case 2:
            parentView.frame = parentView.frame.offsetBy(dx: 8, dy: 16)
        case 4:
            window.frame = window.frame.offsetBy(dx: 4, dy: 12)
        case 6:
#if targetEnvironment(simulator)
            // The XCUITest collects the report through this label.
            status.accessibilityValue = lines.joined(separator: "\n")
#endif
            status.text = "complete"
            return
        default:
            sample.revision += 1
        }
        view.layoutIfNeeded()
        schedule(stage + 1)
    }

    private func text(_ rect: CGRect) -> String {
        String(format: "%.2f,%.2f,%.2f,%.2f", rect.minX, rect.minY, rect.width, rect.height)
    }
}

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let measureGlobalMove = "IPA_HLE_H6_GLOBAL_MOVE".withCString { getenv($0) != nil }
        let measureWideStacked = "IPA_HLE_H6_WIDE_STACKED".withCString { getenv($0) != nil }
#if targetEnvironment(simulator)
        if !measureGlobalMove {
            let log = NSTemporaryDirectory() + "ipa-hle-console.log"
            log.withCString { _ = freopen($0, "w", stdout) }
            setvbuf(stdout, nil, _IONBF, 0)
        }
#endif
        fixtureLog("SHC_START")
        let window = UIWindow(frame: UIScreen.main.bounds)
        if measureGlobalMove {
            window.rootViewController = GlobalMoveController()
        } else if measureWideStacked {
            window.rootViewController = UIHostingController(rootView: WideStackedRoot())
        } else {
            window.rootViewController = ViewController()
        }
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
