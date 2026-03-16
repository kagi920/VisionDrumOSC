import SwiftUI

@main
struct VisionDrumOSCApp: App {
    @StateObject private var model = DrumKitModel()

    var body: some Scene {
        WindowGroup(id: "drum-kit") {
            DrumAvatarView()
                .environmentObject(model)
        }
        .windowStyle(.plain)
        .defaultSize(CGSize(width: 700, height: 700))

        WindowGroup(id: "settings") {
            SettingsPanel()
                .environmentObject(model)
        }
        .windowStyle(.plain)
        .defaultSize(CGSize(width: 380, height: 560))
    }
}
