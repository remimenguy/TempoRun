import SwiftUI
import TempoRunKit

/// Shows the screen for the current phase and reports problems.
struct RootView: View {
    @Bindable var model: RunModel
    @Environment(\.openURL) private var openURL
    private let requests = LaunchRequests.shared

    var body: some View {
        ZStack {
            Color.ground.ignoresSafeArea()
            screen.transition(.opacity)
        }
        .foregroundStyle(.ink)
        .tint(.ink)
        .animation(.smooth(duration: 0.3), value: screenID)
        .onChange(of: screenID) { _, screen in
            // iOS pauses the search if the iPhone locks itself.
            UIApplication.shared.isIdleTimerDisabled = screen == .searching
        }
        .sensoryFeedback(.success, trigger: screenID) { _, new in new == .created }
        .onOpenURL { url in
            if let link = NewPlaylistLink(url: url) { requests.pending = link }
        }
        .onChange(of: requests.pending, initial: true) { _, link in
            guard let link else { return }
            requests.pending = nil
            model.startNewPlaylist(cadence: link.cadence.map(Cadence.init), minutes: link.minutes)
        }
        .onChange(of: model.plan, initial: true) { _, plan in
            LaunchRequests.updateQuickAction(for: plan)
        }
        .alert(model.problem?.title ?? "", isPresented: showsProblem, presenting: model.problem) { problem in
            if problem.opensSettings {
                Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                Button("Not now", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { problem in
            Text(problem.message)
        }
    }

    @ViewBuilder private var screen: some View {
        switch model.phase {
        case .setup: SetupView(model: model)
        case .searching(let progress): SearchView(model: model, progress: progress)
        case .review, .creating: ReviewView(model: model)
        case .created(let playlist): CreatedView(model: model, playlist: playlist)
        }
    }

    private enum ScreenID { case setup, searching, review, created }

    private var screenID: ScreenID {
        switch model.phase {
        case .setup: .setup
        case .searching: .searching
        case .review, .creating: .review
        case .created: .created
        }
    }

    private var showsProblem: Binding<Bool> {
        Binding { model.problem != nil } set: { if !$0 { model.problem = nil } }
    }
}

/// A scrolling screen with its main action pinned to the bottom.
struct ActionScreen<Content: View, Actions: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) { actions }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.ground)
        }
    }
}

extension TimeInterval {
    /// Whole minutes, as runners talk about them: "1 minute", "38 minutes".
    var minutesText: String {
        Duration.seconds(self).formatted(.units(allowed: [.minutes], width: .wide, fractionalPart: .hide(rounded: .toNearestOrEven)))
    }
}
