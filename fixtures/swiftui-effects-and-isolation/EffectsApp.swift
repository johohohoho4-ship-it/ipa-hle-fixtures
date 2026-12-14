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

private struct VerticalIsolationGrid: View {
    private func guide(_ name: String, _ alignment: VerticalAlignment) -> some View {
        Color.red.frame(width: 52, height: 16)
            .measured(name)
            .alignmentGuide(alignment) { _ in 7 }
    }

    private func row<Content: View>(_ name: String, _ alignment: VerticalAlignment,
                                    @ViewBuilder _ content: () -> Content) -> some View {
        HStack(alignment: alignment, spacing: 0) {
            content().measured(name + ".container")
            Color.blue.frame(width: 4, height: 20).measured(name + ".neighbor")
        }
    }

    var body: some View {
        VStack(spacing: 2) {
            row("vtop.control", .top) { guide("vtop.control.inner", .top) }
            row("vtop.geometry", .top) { GeometryReader { _ in guide("vtop.geometry.inner", .top) }.frame(width: 100, height: 30) }
            row("vtop.scroll", .top) { ScrollView { guide("vtop.scroll.inner", .top) }.frame(width: 100, height: 30) }
            row("vtop.list", .top) { List { guide("vtop.list.inner", .top) }.listStyle(.plain).frame(width: 100, height: 30) }
            row("vtop.form", .top) { Form { guide("vtop.form.inner", .top) }.frame(width: 100, height: 30) }
            row("vtop.nav", .top) { NavigationStack { guide("vtop.nav.inner", .top) }.frame(width: 100, height: 30) }
            row("vtop.tabs", .top) { TabView { guide("vtop.tabs.inner", .top) }.frame(width: 100, height: 30) }

            row("vbottom.control", .bottom) { guide("vbottom.control.inner", .bottom) }
            row("vbottom.geometry", .bottom) { GeometryReader { _ in guide("vbottom.geometry.inner", .bottom) }.frame(width: 100, height: 30) }
            row("vbottom.scroll", .bottom) { ScrollView { guide("vbottom.scroll.inner", .bottom) }.frame(width: 100, height: 30) }
            row("vbottom.list", .bottom) { List { guide("vbottom.list.inner", .bottom) }.listStyle(.plain).frame(width: 100, height: 30) }
            row("vbottom.form", .bottom) { Form { guide("vbottom.form.inner", .bottom) }.frame(width: 100, height: 30) }
            row("vbottom.nav", .bottom) { NavigationStack { guide("vbottom.nav.inner", .bottom) }.frame(width: 100, height: 30) }
            row("vbottom.tabs", .bottom) { TabView { guide("vbottom.tabs.inner", .bottom) }.frame(width: 100, height: 30) }
        }
        .frame(width: 240, alignment: .leading)
        .measured("vertical-isolation")
    }
}

private func widthName(_ width: CGFloat?) -> String { width.map { String(Int($0)) } ?? "full" }

/// The greedy 16-point row content: its frame shows the row's leading and trailing inset.
private func probe(_ name: String) -> some View {
    Color.red.frame(height: 16).measured(name)
}

private struct PlainCellWidths: View {
    private func cell(_ width: CGFloat?) -> some View {
        let name = "cells.plain." + widthName(width)
        return List { probe(name + ".inner") }
            .listStyle(.plain)
            .frame(width: width, height: 46)
            .measured(name + ".container")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            cell(150)
            cell(250)
            cell(300)
            cell(320)
            cell(340)
            cell(360)
            cell(370)
            cell(375)
            cell(380)
            cell(385)
            cell(390)
            cell(nil)
        }
    }
}

private struct FormCellWidths: View {
    private func cell(_ width: CGFloat?) -> some View {
        let name = "cells.form." + widthName(width)
        return Form { probe(name + ".inner") }
            .frame(width: width, height: 90)
            .measured(name + ".container")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            cell(150)
            cell(250)
            cell(320)
            cell(360)
            cell(375)
            cell(385)
            cell(nil)
        }
    }
}

private struct GroupedCellWidths: View {
    private func cell(_ width: CGFloat?) -> some View {
        let name = "cells.grouped." + widthName(width)
        return List { probe(name + ".inner") }
            .frame(width: width, height: 90)
            .measured(name + ".container")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            cell(150)
            cell(250)
            cell(320)
            cell(360)
            cell(375)
            cell(385)
            cell(nil)
        }
    }
}

private struct HeaderCells: View {
    private func plain(_ width: CGFloat?) -> some View {
        let name = "cells.hplain." + widthName(width)
        return List {
            Section(header: Text("Kopf").measured(name + ".header")) { probe(name + ".inner") }
        }
        .listStyle(.plain)
        .frame(width: width, height: 110)
        .measured(name + ".container")
    }

    private func form(_ width: CGFloat?) -> some View {
        let name = "cells.hform." + widthName(width)
        return Form {
            Section(header: Text("Kopf").measured(name + ".header")) { probe(name + ".inner") }
        }
        .frame(width: width, height: 110)
        .measured(name + ".container")
    }

    private func grouped(_ width: CGFloat?) -> some View {
        let name = "cells.hgrouped." + widthName(width)
        return List {
            Section(header: Text("Kopf").measured(name + ".header")) { probe(name + ".inner") }
        }
        .frame(width: width, height: 110)
        .measured(name + ".container")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            plain(150)
            form(150)
            grouped(150)
            plain(nil)
            form(nil)
            grouped(nil)
        }
    }
}

private struct SectionCells: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Form {
                Section(header: Text("Kopf").measured("cells.sform.header")) {
                    probe("cells.sform.a")
                    probe("cells.sform.b")
                }
                Section { probe("cells.sform.c") }
            }
            .frame(height: 240)
            .measured("cells.sform.container")
            List {
                Section(header: Text("Kopf").measured("cells.sgrouped.header")) {
                    probe("cells.sgrouped.a")
                    probe("cells.sgrouped.b")
                }
                Section { probe("cells.sgrouped.c") }
            }
            .frame(height: 240)
            .measured("cells.sgrouped.container")
            List {
                Section(header: Text("Kopf").measured("cells.splain.header")) {
                    probe("cells.splain.a")
                    probe("cells.splain.b")
                }
                Section { probe("cells.splain.c") }
            }
            .listStyle(.plain)
            .frame(height: 180)
            .measured("cells.splain.container")
        }
    }
}

/// The cell behind each row (``listRowBackground``): the cell's own frame in both styles.
private struct BackgroundCells: View {
    private func grouped(_ width: CGFloat?) -> some View {
        let name = "cells.bgrouped." + widthName(width)
        return List {
            probe(name + ".inner").listRowBackground(Color.green.measured(name + ".cell"))
        }
        .frame(width: width, height: 90)
        .measured(name + ".container")
    }

    private func plain(_ width: CGFloat?) -> some View {
        let name = "cells.bplain." + widthName(width)
        return List {
            probe(name + ".inner").listRowBackground(Color.green.measured(name + ".cell"))
        }
        .listStyle(.plain)
        .frame(width: width, height: 90)
        .measured(name + ".container")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            grouped(150)
            grouped(nil)
            plain(150)
            plain(nil)
        }
    }
}

private struct CellStep: View {
    let step: Int

    var body: some View {
        if step == 1 {
            PlainCellWidths()
        } else if step == 2 {
            FormCellWidths()
        } else if step == 3 {
            GroupedCellWidths()
        } else if step == 4 {
            HeaderCells()
        } else if step == 5 {
            SectionCells()
        } else {
            BackgroundCells()
        }
    }
}

private struct ProbeContent: View {
    @State private var showGuides = false
    @State private var showVertical = false
    @State private var cellStep = 0

    var body: some View {
        if cellStep == 6 {
            NavigationStack {
                List {
                    Section(header: Text("Kopf").measured("cells.nav.header")) {
                        probe("cells.nav.a")
                        Text("Zeile").measured("cells.nav.text")
                    }
                    Section {
                        Button("Weiter \(cellStep)") { cellStep += 1 }
                            .accessibilityIdentifier("h3r.cells")
                    }
                }
                .measured("cells.nav.container")
                .navigationTitle("Zellen")
            }
        } else if cellStep > 0 {
            VStack(alignment: .leading, spacing: 4) {
                Button("Weiter \(cellStep)") { cellStep += 1 }
                    .accessibilityIdentifier("h3r.cells")
                CellStep(step: cellStep)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            VStack {
                Button("Show cell insets") { cellStep = 1 }
                    .accessibilityIdentifier("h3r.cells")
                Button(showGuides ? "Show effects" : "Show guide boundaries") { showGuides.toggle() }
                    .accessibilityIdentifier("h3r.switch")
                if showGuides {
                    Button(showVertical ? "Show horizontal guides" : "Show vertical guides") {
                        showVertical.toggle()
                    }
                    .accessibilityIdentifier("h3r.vertical")
                    if showVertical {
                        VerticalIsolationGrid()
                    } else {
                        IsolationGrid()
                    }
                } else {
                    EffectGrid()
                }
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
