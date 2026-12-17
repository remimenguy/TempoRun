import SwiftUI
import TempoRunKit

/// Where the runner plans the run: cadence, music and length.
struct SetupView: View {
    @Bindable var model: RunModel

    var body: some View {
        ActionScreen {
            VStack(alignment: .leading, spacing: 0) {
                TopBar { AppleMusicBadge() }
                Headline("Plan your run")
                    .padding(.top, 20)
                Text("Apple Music playlists that match your steps.")
                    .typeStyle(.body)
                    .foregroundStyle(.inkSecondary)
                    .padding(.top, 6)
                CadenceCard(cadence: $model.plan.cadence)
                    .padding(.top, 16)
                length.padding(.top, 12)
                music.padding(.top, 22)
            }
        } actions: {
            Button("Find songs", action: model.findSongs)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!model.canSearch)
        }
    }

    private var music: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Music")
                .typeStyle(.strong)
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
        .padding(.vertical, 14)
        .padding(.leading, 20)
        .padding(.trailing, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.card, in: .rect(cornerRadius: 24))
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
        Text("Run length").typeStyle(.strong)
    }

    private var lengthStepper: some View {
        HStack(spacing: 4) {
            Button("Shorter", systemImage: "minus") { changeLength(by: -RunPlan.minuteStep) }
                .disabled(model.plan.minutes <= RunPlan.supportedMinutes.lowerBound)
            Text("\(model.plan.minutes) min")
                .typeStyle(.value)
                .contentTransition(.numericText(value: Double(model.plan.minutes)))
                .animation(.snappy(duration: 0.2), value: model.plan.minutes)
                .fixedSize()
                .frame(minWidth: 76)
            Button("Longer", systemImage: "plus") { changeLength(by: RunPlan.minuteStep) }
                .disabled(model.plan.minutes >= RunPlan.supportedMinutes.upperBound)
        }
        .buttonStyle(RoundButtonStyle(background: .ground))
        .buttonRepeatBehavior(.enabled)
        .sensoryFeedback(.selection, trigger: model.plan.minutes)
    }

    private func changeLength(by minutes: Int) {
        model.plan.minutes += minutes
    }
}

/// The cadence in large figures, its effort, and the ruler that sets it.
private struct CadenceCard: View {
    @Binding var cadence: Cadence

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                ViewThatFits(in: .horizontal) {
                    HStack { title; Spacer(); effort }
                    VStack(alignment: .leading, spacing: 4) { title; effort }
                }
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    BigFigure(value: cadence.stepsPerMinute)
                    Text("spm")
                        .typeStyle(.unit)
                        .foregroundStyle(.inkSecondary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(cadence.stepsPerMinute) steps per minute, \(cadence.effort.title)")

            CadenceRuler(cadence: $cadence)
                .padding(.top, 4)
            HStack {
                Text(verbatim: String(Cadence.supported.lowerBound))
                Spacer()
                Text(verbatim: String(Cadence.supported.upperBound))
            }
            .typeStyle(.unit)
            .foregroundStyle(.inkSecondary)
            .padding(.top, 6)
            .accessibilityHidden(true)
        }
        .card()
    }

    private var title: some View {
        Text("Cadence")
            .typeStyle(.callout)
            .foregroundStyle(.inkSecondary)
    }

    private var effort: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(.appleMusicPink)
                .frame(width: 8, height: 8)
            Text(cadence.effort.title)
                .typeStyle(.callout)
        }
    }
}
