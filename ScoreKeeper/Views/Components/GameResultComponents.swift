import SwiftUI

struct StatMetric: Identifiable {
    let title: String
    let value: String
    var detail = ""
    let tint: PipTint

    var id: String { title }
}

struct StatMetricCard: View {
    let metric: StatMetric

    var titleLineLimit: Int? = 2

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing5) {
            Rectangle()
                .fill(metric.tint.color)
                .frame(width: 10, height: 10)
                .rotationEffect(.degrees(45))

            Text(metric.value)
                .font(AppFonts.scoreMedium)
                .monospacedDigit()
                .foregroundStyle(PipColor.textPrimary)
                .lineLimit(1)

            Text(metric.title)
                .font(PipFont.font(.body, weight: .bold))
                .foregroundStyle(PipColor.textPrimary)
                .lineLimit(titleLineLimit)

            if !metric.detail.isEmpty {
                Text(metric.detail)
                    .font(AppFonts.label)
                    .foregroundStyle(PipColor.textSecondary)
                    .lineLimit(1)
            }
        }
        .padding(AppTheme.spacingSmall)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .background(PipColor.surfaceSunken, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(PipColor.borderHairline, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

struct RoundBreakdownCard: View {
    let round: Round
    let players: [Player]

    private var highestMagnitude: Int {
        max(round.entries.map { abs($0.points) }.max() ?? 0, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            HStack {
                Text("round \(round.roundNumber)")
                    .font(AppFonts.headline)
                    .foregroundStyle(PipColor.textPrimary)
                    .monospacedDigit()

                Spacer()

                Rectangle()
                    .fill(round.roundNumber.isMultiple(of: 2) ? PipColor.tintRed : PipColor.tintBlue)
                    .frame(width: 12, height: 12)
                    .rotationEffect(.degrees(45))
                    .accessibilityHidden(true)
            }

            Rectangle()
                .fill(PipColor.borderHairline)
                .frame(height: 1)

            ForEach(players, id: \.id) { player in
                let points = round.entry(for: player.id)?.points ?? 0

                VStack(spacing: AppTheme.spacing5) {
                    HStack(spacing: AppTheme.spacingSmall) {
                        BauhausPlayerShape(colorIndex: player.colorIndex, size: 18)

                        Text(player.name)
                            .font(PipFont.font(.body, weight: .semibold))
                            .foregroundStyle(PipColor.textPrimary)
                            .lineLimit(1)

                        Spacer()

                        Text(points > 0 ? "+\(points)" : "\(points)")
                            .font(PipFont.font(.body, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(PipColor.textPrimary)
                            .contentTransition(.numericText(value: Double(points)))
                    }

                    GeometryReader { proxy in
                        Rectangle()
                            .fill(PlayerColors.color(for: player.colorIndex).opacity(0.78))
                            .frame(
                                width: max(
                                    4,
                                    proxy.size.width * CGFloat(abs(points)) / CGFloat(highestMagnitude)
                                )
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 4)
                    .background(PipColor.borderHairline.opacity(0.55))
                }
            }
        }
        .padding(AppTheme.spacingSmall)
        .frame(maxWidth: .infinity, minHeight: 154, alignment: .topLeading)
        .background(PipColor.surfaceSunken, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(PipColor.borderHairline, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

struct FinalScoreDigits: View {
    let value: Int
    @ScaledMetric(relativeTo: .title2) private var digitWidth: CGFloat = 16

    var body: some View {
        HStack(spacing: AppTheme.spacingNone) {
            ForEach(Array(String(value).enumerated()), id: \.offset) { _, digit in
                Text(String(digit))
                    .frame(width: digitWidth)
            }
        }
        .font(AppFonts.scoreSmall)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value)")
    }
}

#if DEBUG
#Preview("Statistic card") {
    StatMetricCard(metric: StatMetric(title: "Game count", value: "18", tint: .blue))
}

#Preview("Round breakdown card") {
    let game = GalleryFixture.session()
    if let round = game.rounds.first {
        RoundBreakdownCard(round: round, players: game.playersInSeatOrder)
    }
}

#Preview("Final score digits") {
    FinalScoreDigits(value: -1_250)
}
#endif
