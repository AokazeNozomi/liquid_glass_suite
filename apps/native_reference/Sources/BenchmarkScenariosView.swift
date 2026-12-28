import SwiftUI

struct BenchmarkRootView: View {
    @ObservedObject var state: ReferenceState

    var body: some View {
        ZStack(alignment: .top) {
            content
                .id(state.resetToken)

            if state.showChrome {
                chromeOverlay
            }
        }
        .onChange(of: state.appearance) { _, _ in
            state.applyWindowAppearance()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state.scenario {
        case .tabBar:
            TabBarScenario(backdrop: state.backdrop)
        default:
            ZStack {
                BackdropView(backdrop: state.backdrop)
                switch state.scenario {
                case .buttonStyles:
                    ButtonStylesScenario()
                case .switchOn:
                    SwitchOnScenario()
                case .sliderVolume:
                    SliderVolumeScenario()
                case .contextMenu:
                    ContextMenuScenario()
                case .tabBar:
                    EmptyView()
                }
            }
        }
    }

    private var chromeOverlay: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Picker("Scenario", selection: $state.scenario) {
                    ForEach(BenchmarkScenario.allCases) { item in
                        Text(item.shortTitle).tag(item)
                    }
                }
                .pickerStyle(.menu)

                Picker("Appearance", selection: $state.appearance) {
                    ForEach(BenchmarkAppearance.allCases) { item in
                        Text(item.shortTitle).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 140)

                Picker("Backdrop", selection: $state.backdrop) {
                    ForEach(BenchmarkBackdrop.allCases) { item in
                        Text(item.shortTitle).tag(item)
                    }
                }
                .pickerStyle(.menu)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassEffect(.regular, in: Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 12
    var lineSpacing: CGFloat = 12

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let rows = layoutRows(maxWidth: proposal.width ?? .infinity, subviews: subviews)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.enumerated().reduce(CGFloat(0)) { partial, entry in
            partial + entry.element.height + (entry.offset > 0 ? lineSpacing : 0)
        }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let rows = layoutRows(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for item in row.items {
                item.subview.place(
                    at: CGPoint(x: x, y: y + (row.height - item.size.height) / 2),
                    proposal: ProposedViewSize(item.size)
                )
                x += item.size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct RowItem {
        let subview: LayoutSubview
        let size: CGSize
    }

    private struct Row {
        var items: [RowItem] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func layoutRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            let needed = current.items.isEmpty ? size.width : current.width + spacing + size.width
            if !current.items.isEmpty && needed > maxWidth {
                rows.append(current)
                current = Row(items: [RowItem(subview: subview, size: size)], width: size.width, height: size.height)
            } else {
                current.items.append(RowItem(subview: subview, size: size))
                current.width = needed
                current.height = max(current.height, size.height)
            }
        }
        if !current.items.isEmpty {
            rows.append(current)
        }
        return rows
    }
}

private struct ButtonStylesScenario: View {
    var body: some View {
        FlowLayout(spacing: 12, lineSpacing: 12) {
            Button("filled") {}
                .buttonStyle(.glass)
            Button("prominent") {}
                .buttonStyle(.glassProminent)
            Button("plain") {}
                .buttonStyle(.plain)
            Button("Disabled") {}
                .buttonStyle(.glass)
                .disabled(true)
        }
        .padding(.horizontal, 16)
    }
}

private struct SwitchOnScenario: View {
    @State private var isOn = true

    var body: some View {
        Toggle("", isOn: $isOn)
            .labelsHidden()
    }
}

private struct SliderVolumeScenario: View {
    @State private var value = 0.45

    var body: some View {
        Slider(value: $value, in: 0...1)
            .frame(width: 300)
    }
}

private struct ContextMenuScenario: View {
    var body: some View {
        Text("Touch and hold")
            .padding(20)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .accessibilityIdentifier("context_menu_target")
            .contextMenu {
                Button("Copy", systemImage: "doc.on.doc") {}
                Button("Share", systemImage: "square.and.arrow.up") {}
                Button("Delete", systemImage: "trash", role: .destructive) {}
            }
    }
}

private enum BenchmarkTab: Hashable {
    case home
    case library
    case settings
    case search
}

private struct TabBarScenario: View {
    let backdrop: BenchmarkBackdrop
    @State private var selectedTab: BenchmarkTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house", value: BenchmarkTab.home) {
                BackdropView(backdrop: backdrop)
            }
            Tab("Library", systemImage: "book", value: BenchmarkTab.library) {
                BackdropView(backdrop: backdrop)
            }
            Tab("Settings", systemImage: "gearshape", value: BenchmarkTab.settings) {
                BackdropView(backdrop: backdrop)
            }
            Tab(value: BenchmarkTab.search, role: .search) {
                BackdropView(backdrop: backdrop)
            }
        }
    }
}
