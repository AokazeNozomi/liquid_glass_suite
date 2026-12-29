import Combine
import Foundation
import SwiftUI
import UIKit

enum BenchmarkScenario: String, CaseIterable, Identifiable {
    case buttonStyles = "controls/glassbutton/styles"
    case switchOn = "controls/glassswitch/on"
    case sliderVolume = "controls/glassslider/volume"
    case contextMenu = "presentations/glasscontextmenu/long-press"
    case tabBar = "navigation/glasstabbar/tabs"
    case tabBarMinimized = "navigation/glasstabbar/minimized"
    case tabBarSearchActive = "navigation/glasstabbar/search-active"
    case tabBarWithAccessory = "navigation/glasstabbar/with-accessory"
    case navBarToolbar = "navigation/glassnavbar/toolbar"
    case sidebarSplitView = "navigation/glasssidebar/split"
    case darkGlassOpticsProbe = "probe/dark-glass-optics"

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .buttonStyles: "Buttons"
        case .switchOn: "Switch"
        case .sliderVolume: "Slider"
        case .contextMenu: "Menu"
        case .tabBar: "TabBar"
        case .tabBarMinimized: "TabMin"
        case .tabBarSearchActive: "TabSearch"
        case .tabBarWithAccessory: "TabAcc"
        case .navBarToolbar: "NavTool"
        case .sidebarSplitView: "Sidebar"
        case .darkGlassOpticsProbe: "Probe"
        }
    }
}

enum BenchmarkAppearance: String, CaseIterable, Identifiable {
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme {
        switch self {
        case .light: .light
        case .dark: .dark
        }
    }

    var uiStyle: UIUserInterfaceStyle {
        switch self {
        case .light: .light
        case .dark: .dark
        }
    }

    var shortTitle: String {
        rawValue.capitalized
    }
}

enum BenchmarkBackdrop: String, CaseIterable, Identifiable {
    case spectrum
    case grid
    case paper
    case ink
    case cyan

    var id: String { rawValue }

    var shortTitle: String {
        rawValue.capitalized
    }
}

@MainActor
final class ReferenceState: ObservableObject {
    @Published var scenario: BenchmarkScenario = .buttonStyles
    @Published var appearance: BenchmarkAppearance = .light
    @Published var backdrop: BenchmarkBackdrop = .spectrum
    @Published var showChrome: Bool = true
    @Published var resetToken: UUID = UUID()

    init() {
        applyLaunchArguments(ProcessInfo.processInfo.arguments)
        applyWindowAppearance()
    }

    func apply(url: URL) {
        guard url.scheme?.lowercased() == "lgref",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let items = components.queryItems else {
            return
        }

        for item in items {
            guard let value = item.value else { continue }
            applySetting(key: item.name, value: value)
        }
        resetToken = UUID()
        applyWindowAppearance()
    }

    func applyWindowAppearance() {
        let style = appearance.uiStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
    }

    private func applyLaunchArguments(_ args: [String]) {
        var index = 1
        while index + 1 < args.count {
            let flag = args[index]
            let value = args[index + 1]
            switch flag {
            case "-scenario":
                applySetting(key: "scenario", value: value)
                index += 2
            case "-appearance":
                applySetting(key: "appearance", value: value)
                index += 2
            case "-backdrop":
                applySetting(key: "backdrop", value: value)
                index += 2
            case "-chrome":
                applySetting(key: "chrome", value: value)
                index += 2
            default:
                index += 1
            }
        }
    }

    private func applySetting(key: String, value: String) {
        switch key.lowercased() {
        case "scenario":
            if let match = BenchmarkScenario(rawValue: value) {
                scenario = match
            }
        case "appearance":
            if let match = BenchmarkAppearance(rawValue: value.lowercased()) {
                appearance = match
            }
        case "backdrop":
            if let match = BenchmarkBackdrop(rawValue: value.lowercased()) {
                backdrop = match
            }
        case "chrome":
            showChrome = value != "0" && value.lowercased() != "false"
        default:
            break
        }
    }
}
