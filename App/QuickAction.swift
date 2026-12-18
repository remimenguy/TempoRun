import SwiftUI
import TempoRunKit

/// The "New playlist" quick action on the Home Screen icon, and the links that start a playlist.
///
/// UIKit hands quick actions to the scene delegate, and the widget's link arrives through
/// `onOpenURL`. Both end up here, and `RootView` starts the playlist.
@MainActor
@Observable
final class LaunchRequests {
    static let shared = LaunchRequests()
    static let newPlaylistType = "com.squarepebble.temporun.new-playlist"

    /// A playlist to start as soon as the screen can show it.
    var pending: NewPlaylistLink?

    /// Shows the runner's current plan under the quick action, so a long press says what it starts.
    static func updateQuickAction(for plan: RunPlan) {
        UIApplication.shared.shortcutItems = [
            UIApplicationShortcutItem(
                type: newPlaylistType,
                localizedTitle: String(localized: "New playlist"),
                localizedSubtitle: "\(plan.cadence.stepsPerMinute) spm · \(plan.minutes) min",
                icon: UIApplicationShortcutIcon(systemImageName: "music.note.list")
            )
        ]
    }

    /// - Returns: Whether the item was a TempoRun quick action.
    @discardableResult
    func handle(_ item: UIApplicationShortcutItem) -> Bool {
        guard item.type == Self.newPlaylistType else { return false }
        pending = NewPlaylistLink()
        return true
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = QuickActionSceneDelegate.self
        return configuration
    }
}

/// Receives the quick action, whether it launches the app or brings it back.
final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        if let item = connectionOptions.shortcutItem {
            LaunchRequests.shared.handle(item)
        }
    }

    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem) async -> Bool {
        LaunchRequests.shared.handle(shortcutItem)
    }
}
