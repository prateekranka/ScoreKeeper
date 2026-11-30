#if DEBUG
import SwiftUI

struct PipCountArtworkCatalogPreview: View {
    private let assets: [(String, PipCountIllustrationAsset)] = [
        ("Hero", .hero),
        ("Empty state", .emptyState),
        ("Score", .scoreEmblem),
        ("Crew", .crewEmblem),
        ("Unlimited", .unlimitedEmblem),
        ("Celebration", .celebrationEmblem)
    ]

    private let scenes: [(String, PipCountArtworkScene)] = [
        ("Home", .home),
        ("Home empty", .homeEmpty),
        ("Game picker", .gamePicker),
        ("Player setup", .playerSetup),
        ("Game settings", .gameSettings),
        ("Handwriting", .handwriting),
        ("Scoring", .scoring),
        ("Game over", .gameOver),
        ("Paywall", .paywall),
        ("Onboarding score", .onboardingScore),
        ("Onboarding setup", .onboardingSetup),
        ("Onboarding history", .onboardingHistory),
        ("Roster", .roster)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppTheme.spacing28) {
                    previewSection(title: "vector assets") {
                        LazyVGrid(columns: columns, spacing: AppTheme.spacingMedium) {
                            ForEach(assets, id: \.0) { item in
                                previewCard(title: item.0) {
                                    PipCountAssetArtwork(asset: item.1)
                                        .frame(height: 150)
                                }
                            }
                        }
                    }

                    previewSection(title: "screen routing") {
                        LazyVGrid(columns: columns, spacing: AppTheme.spacingMedium) {
                            ForEach(scenes, id: \.0) { item in
                                previewCard(title: item.0) {
                                    PipCountGeometricArtwork(scene: item.1)
                                        .frame(height: 150)
                                }
                            }
                        }
                    }

                    previewSection(title: "player pieces") {
                        HStack(spacing: AppTheme.spacingLarge) {
                            ForEach(0..<8, id: \.self) { index in
                                VStack(spacing: AppTheme.spacing8) {
                                    BauhausPlayerShape(colorIndex: index, size: AppTheme.touchMinimum)
                                    Text("\(index + 1)")
                                        .font(AppFonts.label)
                                        .foregroundStyle(PipColor.textSecondary)
                                }
                            }
                        }
                        .padding(AppTheme.spacing20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
                    }
                }
                .padding(AppTheme.spacingLarge)
            }
            .appBackground()
            .navigationTitle("pipcount artwork")
        }
    }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: 220), spacing: AppTheme.spacingMedium)]
    }

    private func previewSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing14) {
            Text(title)
                .font(AppFonts.title)
                .foregroundStyle(PipColor.textPrimary)
            content()
        }
    }

    private func previewCard<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            content()
                .frame(maxWidth: .infinity)
            Text(title)
                .font(PipFont.font(.body, weight: AppFonts.semiboldWeight))
                .foregroundStyle(PipColor.textSecondary)
        }
        .padding(AppTheme.spacing14)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
    }
}

#Preview("Artwork catalogue") {
    PipCountArtworkCatalogPreview()
}
#endif
