import SwiftUI
import TempoRunKit

@main
struct TempoRunApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var model = AppDependencies.makeModel()

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
        }
    }
}

@MainActor
enum AppDependencies {
    static func makeModel() -> RunModel {
        #if DEBUG
        if DemoMusicService.isRequested {
            return RunModel(music: DemoMusicService(), analyzer: DemoTempoAnalyzer())
        }
        #endif
        let cache = TempoCache(fileURL: .cachesDirectory.appending(path: "tempos.json"))
        return RunModel(music: AppleMusicService(), analyzer: PreviewTempoAnalyzer(cache: cache), cache: cache)
    }
}
