import SwiftUI
import UIKit

/// Fixed-layout scorecard rendered to a shareable image.
///
/// Game-over recap and game-detail screens share this card instead of plain
/// text, so the recipient sees the final scoreboard as a picture. Layout and
/// type are fixed (not dynamic-type or dark-mode driven) so the image reads
/// the same way in every share destination; the card forces the light scheme.
struct ScorecardShareCard: View {
    let session: GameSession
    let engine: GameEngine

    private let cardWidth: CGFloat = 360

    var body: some View {
        ZStack(alignment: .top) {
            PipColor.surfacePage

            VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
                header

                Text(session.gameType.displayName)
                    .font(AppFonts.size(AppFonts.size32, weight: .black))
                    .foregroundStyle(PipColor.textPrimary)
                    .lineLimit(2)
                    .padding(.top, AppTheme.spacingMedium)

                Text(resultLine)
                    .font(AppFonts.size(AppFonts.size21, weight: .bold))
                    .foregroundStyle(PipColor.textLink)
                    .lineLimit(2)
                    .padding(.top, AppTheme.spacing5)

                Rectangle()
                    .fill(PipColor.tintGreen)
                    .frame(width: 88, height: 5)
                    .padding(.top, AppTheme.spacing14)

                HStack(alignment: .firstTextBaseline, spacing: AppTheme.spacing8) {
                    Text("final scores")
                        .font(PipFont.font(.body, weight: .bold))
                        .foregroundStyle(PipColor.textPrimary)

                    Spacer()

                }
                .padding(.top, AppTheme.spacingLarge)
                .padding(.bottom, AppTheme.spacingSmall)

                if standings.isEmpty {
                    Text("no scores recorded")
                        .font(PipFont.font(.body))
                        .foregroundStyle(PipColor.textSecondary)
                        .padding(.vertical, AppTheme.spacing14)
                } else {
                    ForEach(standings) { standing in
                        standingRow(standing)
                    }
                }

                Rectangle()
                    .fill(PipColor.borderHairline)
                    .frame(height: 1)
                    .padding(.top, AppTheme.spacingMedium)

                Text(roundsLine)
                    .font(PipFont.font(.body))
                    .foregroundStyle(PipColor.textSecondary)
                    .padding(.top, AppTheme.spacing12)
            }
            .padding(AppTheme.spacing22)
            .background(
                PipColor.surfaceCard,
                in: RoundedRectangle(cornerRadius: AppTheme.cornerRadius26, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadius26, style: .continuous)
                    .strokeBorder(PipColor.borderStrong.opacity(0.45), lineWidth: 1)
            }
            .padding(AppTheme.spacing18)
        }
        .frame(width: cardWidth)
        .environment(\.colorScheme, .light)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppTheme.spacing8) {
            Text("pipcount")
                .font(PipFont.font(.body, weight: .bold))
                .foregroundStyle(PipColor.textPrimary)

            Spacer()

            Text(dateLine)
                .font(PipFont.font(.body))
                .foregroundStyle(PipColor.textSecondary)
        }
    }

    private func standingRow(_ standing: PlayerStanding) -> some View {
        HStack(spacing: AppTheme.spacingSmall) {
            Text("\(standing.rank)")
                .font(PipFont.font(.body, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(PipColor.textSecondary)
                .frame(width: 20, alignment: .leading)

            Rectangle()
                .fill(PlayerColors.color(for: standing.player.colorIndex))
                .frame(width: 10, height: 10)
                .rotationEffect(.degrees(45))

            Text(standing.player.name)
                .font(PipFont.font(.body, weight: standing.isWinner ? .bold : .semibold))
                .foregroundStyle(PipColor.textPrimary)
                .lineLimit(1)
                .layoutPriority(1)

            Spacer(minLength: 8)

            Text("\(standing.score)")
                .font(AppFonts.size(AppFonts.size17, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(standing.isWinner ? PipColor.accentLeader : PipColor.textPrimary)
                .frame(minWidth: 42, alignment: .trailing)
        }
        .padding(.vertical, AppTheme.spacing9)
        .padding(.horizontal, AppTheme.spacingSmall)
        .background {
            if standing.isWinner {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .fill(PipColor.accentHighlight.opacity(0.10))
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(PipColor.borderHairline.opacity(0.8))
                .frame(height: 0.75)
        }
    }

    private var standings: [PlayerStanding] {
        session.standings(using: engine)
    }

    private var resultLine: String {
        let winners = engine.winners(session: session)
        let names = session.playersInSeatOrder.filter { winners.contains($0.id) }.map(\.name)

        if names.count == 1 {
            return "\(names[0]) won"
        }
        if names.count > 1 {
            return "tie: \(names.joined(separator: " & "))"
        }
        return "no winner"
    }

    private var dateLine: String {
        (session.completedAt ?? session.createdAt).shortDateString
    }

    private var roundsLine: String {
        "\(session.sortedRounds.count.quantityText("round")) played"
    }

    /// Renders the card into a shareable image (3x for crisp results).
    static func shareImage(session: GameSession, engine: GameEngine) -> Image? {
        let renderer = ImageRenderer(content: ScorecardShareCard(session: session, engine: engine))
        renderer.scale = 3
        guard let cgImage = renderer.cgImage else { return nil }
        return Image(uiImage: UIImage(cgImage: cgImage))
    }
}

#if DEBUG
#Preview("Share scorecard") {
    let game = GalleryFixture.session()
    ScorecardShareCard(session: game, engine: GameEngineFactory.engine(for: game.gameType))
}
#endif
