import SwiftUI
import TempoRunKit

/// Where the runner plans the run: cadence, music and length.
struct SetupView: View {
    @Bindable var model: RunModel

    var body: some View {
        ActionScreen {
            VStack(alignment: .leading, spacing: 0) {
                CadenceHeader(cadence: model.plan.cadence)
                CadenceRuler(cadence: $model.plan.cadence)
                    .padding(.top, 12)
                music.padding(.top, 28)
                length.padding(.top, 22)
            }
        } actions: {
            Button("Find songs", action: model.findSongs)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!model.canSearch)
        }
    }

    private var music: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Music")
                .strideStyle(.strong)
                .accessibilityAddTraits(.isHeader)
            FlowLayout {
                ForEach(MusicSource.allCases) { source in
                    Chip(title: source.title, isSelected: model.plan.sources.contains(source)) {
                        model.plan.toggle(source)
                    }
                }
            }
        }
    }

    private var length: some View {
        ViewThatFits(in: .horizontal) {
            HStack { lengthTitle; Spacer(); lengthStepper }
            VStack(alignment: .leading, spacing: 12) { lengthTitle; lengthStepper }
        }
        .accessibilityElement()
        .accessibilityLabel("Run length")
        .accessibilityValue(model.plan.targetDuration.minutesText)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: changeLength(by: RunPlan.minuteStep)
            case .decrement: changeLength(by: -RunPlan.minuteStep)
            @unknown default: break
            }
        }
    }

    private var lengthTitle: some View {
        Text("Run length").strideStyle(.strong)
    }

    private var lengthStepper: some View {
        HStack(spacing: 4) {
            Button("Shorter", systemImage: "minus") { changeLength(by: -RunPlan.minuteStep) }
                .disabled(model.plan.minutes <= RunPlan.supportedMinutes.lowerBound)
            Text("\(model.plan.minutes) min")
                .strideStyle(.strong)
                .monospacedDigit()
                .fixedSize()
                .frame(minWidth: 78)
            Button("Longer", systemImage: "plus") { changeLength(by: RunPlan.minuteStep) }
                .disabled(model.plan.minutes >= RunPlan.supportedMinutes.upperBound)
        }
        .buttonStyle(RoundButtonStyle())
        .buttonRepeatBehavior(.enabled)
        .sensoryFeedback(.selection, trigger: model.plan.minutes)
    }

    private func changeLength(by minutes: Int) {
        model.plan.minutes += minutes
    }
}

/// The wordmark and the cadence, shared by the planning and search screens.
struct CadenceHeader: View {
    let cadence: Cadence

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("TempoRun")
                .strideStyle(.wordmark)
                .accessibilityAddTraits(.isHeader)
            CadenceFigure(cadence: cadence)
                .padding(.top, 36)
            ViewThatFits(in: .horizontal) {
                HStack { unit; Spacer(); effort }
                VStack(alignment: .leading) { unit; effort }
            }
            .padding(.top, 28)
            .accessibilityElement()
            .accessibilityLabel("\(cadence.stepsPerMinute) steps per minute, \(cadence.effort.title)")
        }
    }

    private var unit: some View { Text("steps per minute").strideStyle(.body) }
    private var effort: some View { Text(cadence.effort.title).strideStyle(.strong) }
}
