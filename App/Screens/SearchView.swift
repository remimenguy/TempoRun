import SwiftUI
import TempoRunKit

/// Shows how much of the run is covered while songs are checked.
struct SearchView: View {
    let model: RunModel
    let progress: BuildProgress

    var body: some View {
        ActionScreen {
            VStack(alignment: .leading, spacing: 0) {
                CadenceHeader(cadence: model.plan.cadence)
                RulerTicks(progress: progress.fraction)
                    .frame(height: 60)
                    .padding(.top, 12)
                    .animation(.smooth, value: progress.fraction)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Finding songs")
                        .strideStyle(.title)
                        .accessibilityAddTraits(.isHeader)
                    Text(status)
                        .strideStyle(.body)
                        .monospacedDigit()
                        .foregroundStyle(.inkSecondary)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                .padding(.top, 28)
            }
        } actions: {
            Button("Cancel", action: model.cancelSearch)
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    private var status: String {
        guard progress.checkedSongs > 0 else { return "Asking Apple Music for songs" }
        let found = Int((progress.foundDuration / 60).rounded())
        return "\(found) of \(model.plan.minutes) minutes found, \(progress.checkedSongs) songs checked"
    }
}
