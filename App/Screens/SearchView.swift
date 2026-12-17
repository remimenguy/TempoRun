import SwiftUI
import TempoRunKit

/// Shows how much of the run is covered while songs are checked.
struct SearchView: View {
    let model: RunModel
    let progress: BuildProgress

    private var foundMinutes: Int { Int((progress.foundDuration / 60).rounded()) }

    var body: some View {
        ActionScreen {
            VStack(alignment: .leading, spacing: 0) {
                TopBar { AppleMusicBadge() }
                Headline("Finding songs")
                    .padding(.top, 20)
                Text(status)
                    .typeStyle(.body)
                    .foregroundStyle(.inkSecondary)
                    .padding(.top, 6)
                found.padding(.top, 16)
            }
        } actions: {
            Button("Cancel", action: model.cancelSearch)
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    private var status: String {
        progress.checkedSongs == 0
            ? "Asking Apple Music for songs."
            : "Measuring each song’s tempo on your iPhone."
    }

    private var found: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack { foundTitle; Spacer(); cadence }
                VStack(alignment: .leading, spacing: 4) { foundTitle; cadence }
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                BigFigure(duration: progress.foundDuration)
                Text(verbatim: "of \(model.plan.minutes):00")
                    .typeStyle(.unit)
                    .foregroundStyle(.inkSecondary)
            }
            .padding(.top, 6)
            RulerTicks(progress: progress.fraction)
                .frame(height: 44)
                .padding(.top, 4)
                .animation(.smooth, value: progress.fraction)
            Text(progress.checkedSongs == 1 ? "1 song checked" : "\(progress.checkedSongs) songs checked")
                .typeStyle(.unit)
                .foregroundStyle(.inkSecondary)
                .monospacedDigit()
                .padding(.top, 6)
        }
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(foundMinutes) of \(model.plan.minutes) minutes found, \(progress.checkedSongs) songs checked")
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var foundTitle: some View {
        Text("Found")
            .typeStyle(.callout)
            .foregroundStyle(.inkSecondary)
    }

    private var cadence: some View {
        Text("\(model.plan.cadence.stepsPerMinute) spm")
            .typeStyle(.unit)
            .foregroundStyle(.inkSecondary)
    }
}
