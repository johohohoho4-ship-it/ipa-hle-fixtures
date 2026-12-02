import SwiftUI
import Darwin

/// One `FE_` line per event on stdout; in the simulator stdout goes to the console file the workflow keeps.
func fixtureLog(_ line: String) {
    let text = line + "\n"
    _ = text.withCString { write(1, $0, strlen($0)) }
}

func layoutLine<T>(_ name: String, _ type: T.Type) {
    fixtureLog("FE_LAYOUT \(name) size=\(MemoryLayout<T>.size) stride=\(MemoryLayout<T>.stride) align=\(MemoryLayout<T>.alignment)")
}

@main
struct SwiftUIForEachApp: App {
    init() {
#if targetEnvironment(simulator)
        let log = NSTemporaryDirectory() + "ipa-hle-console.log"
        log.withCString { _ = freopen($0, "w", stdout) }
        setvbuf(stdout, nil, _IONBF, 0)
#endif
        fixtureLog("FE_START")
        layoutLine("ArraySlice<String>", ArraySlice<String>.self)
        layoutLine("ClosedRange<Int>", ClosedRange<Int>.self)
        layoutLine("ContiguousArray<String>", ContiguousArray<String>.self)
        layoutLine("ReversedCollection<[String]>", ReversedCollection<[String]>.self)
        layoutLine("(key: String, value: Int)", (key: String, value: Int).self)
        layoutLine("ForEach<ClosedRange<Int>,Int,Text>", ForEach<ClosedRange<Int>, Int, Text>.self)
        layoutLine("ForEach<ArraySlice<String>,String,Text>", ForEach<ArraySlice<String>, String, Text>.self)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// `ForEach(_:id:content:)` over the random-access collections beside `Range<Int>` and `Array`
/// (H2): a closed range, a contiguous array, an array slice, a reversed array and a dictionary
/// sorted by key, identified by the tuple's `key`. Each row logs when it appears.
struct ContentView: View {
    private let letters = ["a", "b", "c", "d"]
    private let contiguous: ContiguousArray<String> = ["x", "y"]
    private let scores = ["mia": 3, "ben": 7, "zoe": 1]

    var body: some View {
        VStack(spacing: 4) {
            ForEach(1...3, id: \.self) { number in
                Text("closed \(number)")
                    .accessibilityIdentifier("foreach.closed.\(number)")
                    .onAppear { fixtureLog("FE_ROW closed \(number)") }
            }
            ForEach(contiguous, id: \.self) { item in
                Text("contiguous \(item)")
                    .accessibilityIdentifier("foreach.contiguous.\(item)")
                    .onAppear { fixtureLog("FE_ROW contiguous \(item)") }
            }
            ForEach(letters[1..<3], id: \.self) { item in
                Text("slice \(item)")
                    .accessibilityIdentifier("foreach.slice.\(item)")
                    .onAppear { fixtureLog("FE_ROW slice \(item)") }
            }
            ForEach(letters.reversed(), id: \.self) { item in
                Text("reversed \(item)")
                    .accessibilityIdentifier("foreach.reversed.\(item)")
                    .onAppear { fixtureLog("FE_ROW reversed \(item)") }
            }
            ForEach(scores.sorted(by: { $0.key < $1.key }), id: \.key) { pair in
                Text("sorted \(pair.key)=\(pair.value)")
                    .accessibilityIdentifier("foreach.sorted.\(pair.key)")
                    .onAppear { fixtureLog("FE_ROW sorted \(pair.key)=\(pair.value)") }
            }
        }
    }
}
