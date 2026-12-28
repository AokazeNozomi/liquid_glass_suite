import SwiftUI

@main
struct NativeReferenceApp: App {
    @StateObject private var state = ReferenceState()

    var body: some Scene {
        WindowGroup {
            BenchmarkRootView(state: state)
                .preferredColorScheme(state.appearance.colorScheme)
                .onOpenURL { url in
                    state.apply(url: url)
                }
                .onAppear {
                    state.applyWindowAppearance()
                }
        }
    }
}
