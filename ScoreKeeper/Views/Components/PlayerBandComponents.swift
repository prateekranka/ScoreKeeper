import SwiftUI

struct PlayerSetupRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let seat: Int
    let name: String
    var onChangeShape: () -> Void = {}
    var onRemove: () -> Void = {}

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            Button(action: onChangeShape) {
                PlayerMark(seat: seat, size: 32)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Change mark for \(name)")

            Text(name)
                .font(AppFonts.body)
                .foregroundStyle(ClubhouseTheme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(ClubhouseTheme.ink)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(name)")
        }
        .padding(.horizontal, AppTheme.spacingSmall)
        .frame(minHeight: 56)
        .background(ClubhouseTheme.paperCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium))
    }
}

struct ScoreBandData: Identifiable {
    let id: Int
    let seat: Int
    let name: String
    let total: Int
    var delta: Int?
    var isLeader = false
    var isTied = false
    var isCollapsed = false
}

struct ScoreBand: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let player: ScoreBandData
    var onSelect: () -> Void = {}

    private var lastRound: String {
        guard let delta = player.delta else { return "No score last round" }
        return "\(delta > 0 ? "+" : "")\(delta.formatted()) last round"
    }

    var body: some View {
        Button(action: onSelect) {
            bandContent
            .foregroundStyle(ClubhouseTheme.ink)
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.vertical, AppTheme.spacingSmall)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background {
                ClubhouseTheme.paper
                    .overlay(PlayerColors.color(for: max(1, min(player.seat, 15)) - 1).opacity(ClubhouseTheme.bandMix))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(player.name), rank \(player.id), score \(player.total.formatted()), \(player.isTied ? "tied for lead" : player.isLeader ? "leading" : "not leading"), \(lastRound)")
    }

    @ViewBuilder
    private var bandContent: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: AppTheme.spacingXSmall) {
                HStack(spacing: AppTheme.spacingSmall) {
                    Text("\(player.id)")
                        .font(AppFonts.label)
                        .monospacedDigit()
                    PlayerMark(seat: player.seat, mode: .mono, size: 24)
                }
                Text(player.name)
                    .font(AppFonts.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text(player.total.formatted())
                    .font(AppFonts.scoreMedium)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(player.total)))
                if player.isLeader || player.isTied {
                    Label(player.isTied ? "tied for lead" : "leading", systemImage: "crown.fill")
                        .font(AppFonts.caption)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !player.isCollapsed {
                    Text(lastRound)
                        .font(AppFonts.caption)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .center, spacing: AppTheme.spacingSmall) {
                Text("\(player.id)")
                    .font(AppFonts.label)
                    .monospacedDigit()
                    .frame(minWidth: 24)

                PlayerMark(seat: player.seat, mode: .mono, size: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(player.name)
                        .font(AppFonts.headline)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if player.isLeader || player.isTied {
                        Label(player.isTied ? "tied for lead" : "leading", systemImage: "crown.fill")
                            .font(AppFonts.caption)
                    }
                    if !player.isCollapsed {
                        Text(lastRound)
                            .font(AppFonts.caption)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(player.total.formatted())
                    .font(AppFonts.scoreMedium)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(player.total)))
                    .multilineTextAlignment(.trailing)
            }
        }
    }
}

struct PlayerBandStack: View {
    let players: [ScoreBandData]
    var onSelect: (ScoreBandData) -> Void = { _ in }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(players) { player in
                    ScoreBand(player: player) { onSelect(player) }
                }
            }
        }
        .background(ClubhouseTheme.paperCard)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusXLarge))
    }
}
