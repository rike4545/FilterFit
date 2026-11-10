import SwiftUI

/// The short version, shown at the top of Tires results. The full guide is one
/// tap away.
struct TireGuidanceCard: View {
    @State private var drivetrain: Drivetrain = .notSure
    @State private var count: ReplacementCount = .two

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rotation & replacement")
                .font(.dyslexic(.headline))
                .foregroundStyle(.black)

            Picker("Drivetrain", selection: $drivetrain) {
                ForEach(Drivetrain.allCases) { option in
                    Text(option.shortTitle).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityHint("Changes the rotation and replacement advice.")

            if let pattern = TireGuidance.rotationPatterns(for: drivetrain).first {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rotate: \(pattern.title)")
                        .font(.dyslexic(.subheadline).weight(.semibold))
                        .foregroundStyle(.black)
                    ForEach(Array(pattern.moves.enumerated()), id: \.offset) { _, move in
                        Text(move.text)
                            .font(.dyslexic(.caption))
                            .foregroundStyle(.black.opacity(0.75))
                    }
                    if drivetrain.usesAllWheelRules {
                        Text("Sources differ for all-wheel drive. The full guide shows both patterns.")
                            .font(.dyslexic(.caption2))
                            .foregroundStyle(.black.opacity(0.6))
                    }
                }
            }

            Picker("Tires to replace", selection: $count) {
                ForEach(ReplacementCount.allCases) { option in
                    Text(option.title).tag(option)
                }
            }

            Text(TireGuidance.adviceText(
                for: TireGuidance.replacementAdvice(for: drivetrain, count: count),
                drivetrain: drivetrain
            ))
            .font(.dyslexic(.caption))
            .foregroundStyle(.black.opacity(0.8))

            NavigationLink {
                TireGuideView()
            } label: {
                Label("Full tire guide", systemImage: "book.closed.fill")
                    .font(.dyslexic(.subheadline).weight(.semibold))
            }

            Text(TireGuidance.sourcesNote)
                .font(.dyslexic(.caption2))
                .foregroundStyle(.black.opacity(0.6))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

/// The complete guide, under Service. Every rotation pattern is shown, not just
/// the first one.
struct TireGuideView: View {
    @State private var drivetrain: Drivetrain = .notSure
    @State private var count: ReplacementCount = .two

    var body: some View {
        Form {
            Section {
                Picker("Drivetrain", selection: $drivetrain) {
                    ForEach(Drivetrain.allCases) { option in
                        Text(option.shortTitle).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Your drivetrain")
            } footer: {
                Text("Not sure? Badges such as AWD, 4WD, 4x4, xDrive, quattro or 4MATIC mean all-wheel drive. Your owner's manual confirms it.")
            }

            Section {
                ForEach(TireGuidance.rotationPatterns(for: drivetrain)) { pattern in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(pattern.title)
                            .font(.dyslexic(.headline))
                        ForEach(Array(pattern.moves.enumerated()), id: \.offset) { _, move in
                            Text(move.text)
                                .font(.dyslexic(.subheadline))
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Rotation pattern")
            } footer: {
                if drivetrain.usesAllWheelRules {
                    Text(TireGuidance.allWheelPatternNote)
                }
            }

            Section {
                ForEach(Array(TireGuidance.directionalPattern.moves.enumerated()), id: \.offset) { _, move in
                    Text(move.text)
                        .font(.dyslexic(.subheadline))
                }
            } header: {
                Text("Directional tires")
            } footer: {
                Text(TireGuidance.directionalNote)
            }

            Section {
                Text(TireGuidance.rotationInterval)
                    .font(.dyslexic(.subheadline))
            } header: {
                Text("How often")
            }

            Section {
                Picker("Tires to replace", selection: $count) {
                    ForEach(ReplacementCount.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Text(TireGuidance.adviceText(
                    for: TireGuidance.replacementAdvice(for: drivetrain, count: count),
                    drivetrain: drivetrain
                ))
                .font(.dyslexic(.subheadline))
            } header: {
                Text("Replacing tires")
            }

            Section {
                Text("\(TireGuidance.awdTreadLimit32nds)/32″ (about \(String(format: "%.1f", TireGuidance.awdTreadLimitMillimetres)) mm) difference in tread depth")
                    .font(.dyslexic(.subheadline))
            } header: {
                Text("All-wheel-drive limit")
            } footer: {
                Text("Many all-wheel-drive systems allow up to about 4/32″, and some are tighter. Your owner's manual sets the real limit.")
            }

            Section {
                Text(TireGuidance.staggeredNote)
                    .font(.dyslexic(.subheadline))
            } header: {
                Text("Staggered and run-flat")
            }

            Section {
                Text(TireGuidance.sourcesNote)
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Tire Guide")
        .navigationBarTitleDisplayMode(.inline)
    }
}
