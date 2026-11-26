import SwiftUI

@main
struct NightfallApp: App {
    @StateObject private var viewModel = NightfallViewModel()
    @AppStorage("nightfall.useLightAppearance") private var useLightAppearance = false

    var body: some Scene {
        WindowGroup {
            NightfallView(
                viewModel: viewModel,
                useLightAppearance: $useLightAppearance
            )
            .preferredColorScheme(useLightAppearance ? .light : .dark)
            .onOpenURL { url in
                guard let mixID = QuickLaunch.mixID(from: url),
                      let mix = MixLibrary.findById(mixID, in: viewModel.preferences) else { return }
                viewModel.playMix(mix)
            }
        }
    }
}
