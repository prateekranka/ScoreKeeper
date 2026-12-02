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
                .foregroundStyle(PipColor.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(AppFonts.systemFont(size: AppFonts.size18, weight: .semibold))
                    .foregroundStyle(PipColor.textPrimary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(name)")
        }
        .padding(.horizontal, AppTheme.spacingSmall)
        .frame(minHeight: 56)
        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium))
    }
}

/// One row of `PlayerBandStack`. Canvas: `ScoreBand` (04 · Scoring component
/// library, "ScoreBand · narrow states"). `id` is the rank shown in the badge.
struct ScoreBandData: Identifiable {
    enum Entry: Equatable {
        case idle
        case writing
        case entered(Int)
    }

    enum Movement {
        case none, movedUp, movedDown
    }

    let id: Int
    let seat: Int
    let name: String
    let total: Int
    var delta: Int?
    var isLeader = false
    var isTied = false
    var isCollapsed = false
    /// Caption under "Total score", for example "round 3".
    var roundLabel: String?
    var entry: Entry = .idle
    var movement: Movement = .none
    /// Stable key for SwiftUI identity when ranks change (for example a player id).
    var key: String?
    var accessibilityID: String?
    var totalAccessibilityID: String?
}

/// Canvas `ScoreBand`: a full-width band tinted with the seat colour. Left:
/// rank badge and name (open bands add the last-round delta). Middle: total
/// score, last round and the lead. Right: the seat's PlayerMark. Under 400 pt
/// (and at accessibility sizes) the total column moves under the name.
struct ScoreBand: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let player: ScoreBandData
    var onSelect: () -> Void = {}
    @State private var width: CGFloat = 402
    @ScaledMetric(relativeTo: .callout) private var scaledBadge: CGFloat = 34

    private var seatIndex: Int { max(1, min(player.seat, 15)) - 1 }
    private var isOpen: Bool { !player.isCollapsed }
    private var stacked: Bool { dynamicTypeSize.isAccessibilitySize || width < 400 }
    private var compact: Bool { width <= 600 }

    private func signed(_ value: Int) -> String {
        "\(value > 0 ? "+" : value < 0 ? "−" : "")\(abs(value).formatted())"
    }

    private var lastRound: String {
        guard let delta = player.delta else { return "no score last round" }
        return "\(signed(delta)) last round"
    }

    private var standingText: String? {
        if player.isTied { return "tied for lead" }
        if player.isLeader { return "leading" }
        return nil
    }

    var body: some View {
        Button(action: onSelect) {
            content
                .foregroundStyle(PipColor.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                .background {
                    PipColor.surfacePage
                        .overlay(PipColor.seat(seatIndex).opacity(PipColor.seatBandMix))
                }
                .overlay(alignment: .leading) {
                    if player.entry == .writing {
                        RoundedRectangle(cornerRadius: AppTheme.spacing4)
                            .fill(PipColor.textPrimary)
                            .frame(width: AppTheme.spacingXSmall)
                            .padding(.vertical, AppTheme.spacing8)
                            .padding(.leading, AppTheme.spacingXSmall)
                    }
                }
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(PipColor.borderStrong)
                        .frame(height: AppTheme.stroke1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier(player.accessibilityID ?? "score_band_\(player.id)")
        .overlay(alignment: .topTrailing) {
            // Hidden readout so tests and VoiceOver rotors can read the total alone.
            if let totalID = player.totalAccessibilityID {
                Text(player.total.formatted())
                    .font(AppFonts.systemFont(size: AppFonts.size1))
                    .opacity(0.01)
                    .frame(width: 1, height: 1)
                    .accessibilityLabel("\(player.total)")
                    .accessibilityIdentifier(totalID)
                    .allowsHitTesting(false)
            }
        }
    }

    private var accessibilityText: String {
        var parts = ["\(player.name)", "rank \(player.id)", "total \(player.total.formatted())"]
        if let standingText { parts.append(standingText) }
        switch player.entry {
        case .idle: break
        case .writing: parts.append("writing")
        case .entered(let points): parts.append("\(signed(points)) entered")
        }
        switch player.movement {
        case .none: break
        case .movedUp: parts.append("moved up")
        case .movedDown: parts.append("moved down")
        }
        parts.append(lastRound)
        return parts.joined(separator: ", ")
    }

    @ViewBuilder
    private var content: some View {
        if stacked {
            VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
                HStack(alignment: .top, spacing: AppTheme.spacingNone) {
                    lhs
                    mark
                        .frame(width: dynamicTypeSize.isAccessibilitySize ? 64 : AppTheme.spacingXXLarge)
                        .padding(.trailing, AppTheme.spacing8)
                }
                Rectangle().fill(divider).frame(height: 1)
                rhs
            }
        } else {
            HStack(alignment: .top, spacing: AppTheme.spacingNone) {
                lhs
                Rectangle().fill(divider).frame(width: 1)
                rhs.frame(width: compact ? 104 : 156, alignment: .leading)
                mark.frame(width: compact ? 52 : 72)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var divider: Color { PipColor.textPrimary.opacity(0.18) }
    private var badge: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? scaledBadge : (compact ? 34 : AppTheme.spacingXXLarge)
    }

    private var lhs: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingXSmall) {
            HStack(spacing: compact ? AppTheme.spacingSmall : AppTheme.spacing12) {
                Text("\(player.id)")
                    .font(PipFont.font(size: compact ? 16 : 20, weight: .bold, relativeTo: .callout))
                    .monospacedDigit()
                    .frame(width: badge, height: badge)
                    .background(PipColor.textPrimary.opacity(0.11), in: Circle())
                Text(player.name)
                    .font(AppFonts.size(AppFonts.size34, weight: .heavy, relativeTo: .largeTitle))
                    .tracking(-1.36)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.7)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if isOpen, let delta = player.delta {
                HStack(spacing: compact ? AppTheme.spacingSmall : AppTheme.spacing12) {
                    Image(systemName: "arrow.right")
                        .font(AppFonts.size(AppFonts.size15, weight: .bold, relativeTo: .subheadline))
                        .foregroundStyle(PipColor.surfacePage)
                        .frame(width: badge, height: badge)
                        .background(PipColor.textPrimary, in: Circle())
                    Text(signed(delta))
                        .font(AppFonts.size(AppFonts.size34, weight: .heavy, relativeTo: .largeTitle))
                        .tracking(-1.36)
                        .monospacedDigit()
                }
            }
            switch player.entry {
            case .idle:
                EmptyView()
            case .writing:
                Label("Writing", systemImage: "pencil")
                    .font(AppFonts.size(AppFonts.size15, weight: .semibold, relativeTo: .subheadline))
            case .entered(let points):
                Label("\(signed(points)) entered", systemImage: "checkmark")
                    .font(AppFonts.size(AppFonts.size15, weight: .semibold, relativeTo: .subheadline))
            }
        }
        .padding(.top, AppTheme.spacing12)
        .padding(.bottom, compact ? AppTheme.spacing12 : AppTheme.spacingMedium)
        .padding(.leading, compact ? AppTheme.spacing12 : AppTheme.spacing20)
        .padding(.trailing, AppTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rhs: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing2) {
            VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
                Text("Total score")
                if let roundLabel = player.roundLabel {
                    Text(roundLabel)
                }
            }
            .font(AppFonts.size(AppFonts.size12, weight: .heavy, relativeTo: .caption))
            HStack(spacing: AppTheme.spacingXSmall) {
                Text(player.total.formatted())
                    .font(PipFont.font(size: compact ? 22 : 28, weight: .heavy, relativeTo: .title))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(player.total)))
                if player.movement != .none {
                    Image(systemName: player.movement == .movedUp ? "arrow.up" : "arrow.down")
                        .font(AppFonts.size(AppFonts.size12, weight: .bold, relativeTo: .caption))
                        .frame(width: 24, height: 24)
                        .background(PipColor.textPrimary.opacity(0.11), in: Circle())
                        .accessibilityHidden(true)
                }
            }
            Text(lastRound)
                .font(AppFonts.size(AppFonts.size12, relativeTo: .caption))
            if let standingText, isOpen || player.isLeader || player.isTied {
                HStack(spacing: AppTheme.spacingXSmall) {
                    BrassCrown().font(AppFonts.size(AppFonts.size12, relativeTo: .caption))
                    Text(standingText)
                }
                .font(AppFonts.size(AppFonts.size12, relativeTo: .caption))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, isOpen ? (compact ? AppTheme.spacingSmall : AppTheme.spacing12) : AppTheme.spacingXSmall)
        .padding(.horizontal, compact ? AppTheme.spacingSmall : AppTheme.spacing12)
        .frame(maxWidth: stacked ? .infinity : nil, alignment: .leading)
    }

    private var mark: some View {
        PlayerMark(seat: player.seat, mode: .mono, size: compact ? 36 : 44)
            .padding(.top, compact ? AppTheme.spacing20 : AppTheme.spacingLarge)
            .frame(maxWidth: .infinity)
    }
}

/// Canvas `PlayerBandStack`: ScoreBands in one rounded card with a strong
/// border and a soft shadow. Set `scrolls` to false when the screen scrolls.
struct PlayerBandStack: View {
    let players: [ScoreBandData]
    var scrolls = true
    var onSelect: (ScoreBandData) -> Void = { _ in }

    var body: some View {
        Group {
            if scrolls {
                ScrollView { bands }
            } else {
                bands
            }
        }
        .background(PipColor.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusXLarge, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusXLarge, style: .continuous)
                .strokeBorder(PipColor.borderBold, lineWidth: AppTheme.stroke1_5)
        }
    }

    private var bands: some View {
        VStack(spacing: AppTheme.spacingNone) {
            ForEach(players, id: \.identity) { player in
                ScoreBand(player: player) { onSelect(player) }
            }
        }
    }
}

extension ScoreBandData {
    var identity: String { key ?? "\(id)" }
}

#if DEBUG
#Preview("Player setup row") {
    PlayerSetupRow(seat: 5, name: GalleryFixture.multilingualName)
}

#Preview("Score band") {
    ScoreBand(player: ScoreBandData(id: 1, seat: 1, name: GalleryFixture.multilingualName, total: -1_250, isLeader: true))
}

#Preview("Player band stack") {
    PlayerBandStack(players: (1...15).map {
        ScoreBandData(id: $0, seat: $0, name: GalleryFixture.name(for: $0), total: $0)
    })
}
#endif
