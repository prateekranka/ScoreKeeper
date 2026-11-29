import SwiftUI

struct OnboardingGameCover: View {
    let gameType: GameType
    let isSelected: Bool

    var body: some View {
        VStack(spacing: AppTheme.spacing5) {
            GameTypeArtwork(gameType: gameType)
                .frame(height: 42)

            Text(gameType.displayName)
                .font(AppFonts.label)
                .foregroundStyle(isSelected ? PipColor.accentPrimary : PipColor.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 82)
        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(isSelected ? PipColor.accentPrimary : PipColor.borderHairline, lineWidth: isSelected ? 2 : 1)
        }
    }
}

struct OnboardingRosterLine: View {
    let name: String
    let colorIndex: Int

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            PlayerColorPip(colorIndex: colorIndex)
            Text(name)
                .font(PipFont.font(.body, weight: .semibold))
                .foregroundStyle(PipColor.textPrimary)
                .lineLimit(1)
            Spacer()
            Text("roster")
                .columnHeaderStyle()
        }
        .padding(.vertical, AppTheme.spacing7)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(PipColor.borderHairline)
                .frame(height: 1)
        }
    }
}

struct OnboardingPegStrip: View {
    let currentPhase: Int

    var body: some View {
        HStack(spacing: AppTheme.spacingXSmall) {
            ForEach(1...10, id: \.self) { phase in
                Circle()
                    .fill(
                        phase < currentPhase
                            ? PipColor.accentPrimary
                            : phase == currentPhase
                                ? PipColor.accentLeader
                                : PipColor.surfaceSunken
                    )
                    .frame(width: 13, height: 13)
                    .overlay {
                        Circle()
                            .stroke(PipColor.borderHairline, lineWidth: 1)
                    }
            }
        }
        .padding(.top, AppTheme.spacing3)
    }
}

struct OnboardingWritingMock: View {
    var body: some View {
        HStack(spacing: AppTheme.spacingXSmall) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .fill(PipColor.textOnAccent)

                // A little hand-drawn 7: the handwriting entry, in miniature.
                Path { path in
                    path.move(to: CGPoint(x: 14, y: 12))
                    path.addLine(to: CGPoint(x: 40, y: 12))
                    path.addLine(to: CGPoint(x: 24, y: 40))
                }
                .stroke(PipColor.borderBold, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .padding(AppTheme.spacing4)

                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(PipColor.borderBold.opacity(0.72), lineWidth: 1)
            }
            .frame(width: 60, height: 48)

            ZStack {
                Circle()
                    .fill(PipColor.accentPrimary)
                    .frame(width: 34, height: 34)

                Image(systemName: "checkmark")
                    .font(AppFonts.size(AppFonts.size15, weight: .black))
                    .foregroundStyle(PipColor.textOnAccent)
            }
        }
    }
}

struct OnboardingStatsLine: View {
    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            PlayerColorPip(colorIndex: 0, size: 12)
            Text("mina leads head-to-head")
                .font(AppFonts.label)
                .foregroundStyle(PipColor.textPrimary)
                .lineLimit(1)
            Spacer()
            Text("3-1")
                .font(AppFonts.scoreSmall)
                .monospacedDigit()
                .foregroundStyle(PipColor.accentLeader)
        }
        .padding(AppTheme.spacingSmall)
        .background(PipColor.surfaceSunken, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(PipColor.borderHairline, lineWidth: 1)
        }
    }
}

struct OnboardingPageDots: View {
    let count: Int
    let selectedPage: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: AppTheme.spacing7) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == selectedPage ? PipColor.accentPrimary : PipColor.surfaceInverse.opacity(0.28))
                    .frame(width: index == selectedPage ? 24 : 8, height: 8)
                    .opacity(index == selectedPage ? 1 : 0.55)
                    .animation(reduceMotion ? AppMotion.fade : AppMotion.state, value: selectedPage)
            }
        }
        .accessibilityLabel("Onboarding page \(selectedPage + 1) of \(count)")
    }
}

#if DEBUG
#Preview("Onboarding game cover") {
    OnboardingGameCover(gameType: .generic, isSelected: true)
}

#Preview("Onboarding roster line") {
    OnboardingRosterLine(name: GalleryFixture.multilingualName, colorIndex: 2)
}

#Preview("Onboarding peg strip") {
    OnboardingPegStrip(currentPhase: 6)
}

#Preview("Onboarding writing mock") {
    OnboardingWritingMock()
}

#Preview("Onboarding statistics line") {
    OnboardingStatsLine()
}

#Preview("Onboarding page dots") {
    OnboardingPageDots(count: 3, selectedPage: 1)
}
#endif
