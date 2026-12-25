import Defaults
import SwiftUI

struct TuningSection: View {
    @Default(.cornerDeadZonesEnabled) private var deadZonesEnabled

    var body: some View {
        Section("Advanced") {
            TuningRow(title: "Push to cross",
                      help: "How far to push past an edge. Raise it if you cross by accident.",
                      key: .triggerThreshold, range: 1...100, unit: "pt")
            TuningRow(title: "Edge tolerance",
                      help: "How close to an edge counts as touching it.",
                      key: .edgeTolerance, range: 0.5...10, unit: "pt")
            TuningRow(title: "Landing inset",
                      help: "How far inside the target display the cursor lands.",
                      key: .landingInset, range: 0...50, unit: "pt")
            TuningRow(title: "Momentum carry",
                      help: "The most a hard push carries into the target display.",
                      key: .momentumCarry, range: 0...500, unit: "pt")
            TuningRow(title: "Cooldown",
                      help: "The shortest time between two crossings.",
                      key: .warpCooldown, range: 0...1, unit: "s")
            TuningRow(title: "Corner dead zone size",
                      help: "Applies when corner dead zones are on.",
                      key: .cornerDeadZoneSize, range: 5...500, unit: "pt")
                .disabled(!deadZonesEnabled)

            Button("Restore Default Values") {
                Defaults.reset(.triggerThreshold, .edgeTolerance, .landingInset,
                               .momentumCarry, .warpCooldown, .cornerDeadZoneSize)
            }
            .buttonStyle(.borderless)
        }
    }
}

private struct TuningRow: View {
    let title: String
    let help: String
    let range: ClosedRange<Double>
    let unit: String
    @Default private var value: Double
    @State private var draft = ""
    @FocusState private var isEditing: Bool

    init(title: String, help: String, key: Defaults.Key<Double>,
         range: ClosedRange<Double>, unit: String) {
        self.title = title
        self.help = help
        self.range = range
        self.unit = unit
        _value = Default(key)
    }

    var body: some View {
        LabeledContent {
            HStack(spacing: DesignTokens.Spacing.sm) {
                TextField(title, text: $draft)
                    .focused($isEditing)
                    .onSubmit(commit)
                    .onExitCommand {
                        showValue()
                        isEditing = false
                    }
                    .onChange(of: isEditing) { if !isEditing { commit() } }
                    .onChange(of: value, initial: true) { showValue() }
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 70)
                Text(unit)
                    .foregroundStyle(.secondary)
                    .frame(width: 18, alignment: .leading)
            }
        } label: {
            Text(title)
            Text("\(help) \(range.lowerBound.formatted())–\(range.upperBound.formatted()) \(unit).")
        }
    }

    private func commit() {
        if let typed = try? Double(draft, format: .number) {
            value = min(max(typed, range.lowerBound), range.upperBound)
        }
        showValue()
    }

    private func showValue() {
        draft = value.formatted(.number.precision(.fractionLength(0...2)))
    }
}
