#if DEBUG
import SwiftUI

struct ComponentGallery: View {
    @State private var playerCount = ProcessInfo.processInfo.arguments.contains("-gallery-15") ? 15 : 8
    @ScaledMetric(relativeTo: .body) private var markStripHeight: CGFloat = 90

    private var players: [ScoreBandData] {
        (1...playerCount).map { seat in
            ScoreBandData(
                id: seat,
                seat: seat,
                name: seat == 1 ? "Alexandria Longname" : "Player \(seat)",
                total: seat == 1 ? -1_250 : 150 - seat * 7,
                delta: seat == 1 ? -15 : seat,
                isLeader: seat == 1,
                isTied: seat == 2,
                isCollapsed: seat > 2
            )
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
                Text("component gallery")
                    .font(AppFonts.title)
                    .accessibilityIdentifier("component_gallery_title")
                Picker("Players", selection: $playerCount) {
                    Text("8 players").tag(8)
                    Text("15 players").tag(15)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("component_gallery_player_count")
    
                ScrollView(.horizontal) {
                    HStack(spacing: AppTheme.spacingSmall) {
                        ForEach(1...15, id: \.self) { seat in
                            VStack(spacing: AppTheme.spacing4) {
                                PlayerMark(seat: seat, size: 32)
                                PlayerMark(seat: seat, size: 18)
                                Text("\(seat)").font(AppFonts.caption)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Seat \(seat)")
                        }
                    }
                }
                .frame(height: markStripHeight)
                .accessibilityIdentifier("component_gallery_marks")
    
                PlayerSetupRow(seat: 5, name: "Alexandria Longname")
                    .accessibilityIdentifier("component_gallery_setup_row")
    
                PlayerBandStack(players: players)
                    .frame(height: 480)
                    .accessibilityIdentifier("component_gallery_bands")
                Text("end of gallery")
                    .font(AppFonts.caption)
                    .accessibilityIdentifier("component_gallery_end")
            }
            .padding(AppTheme.spacingMedium)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .accessibilityIdentifier("component_gallery_scroll")
        .background(ClubhouseTheme.paper.ignoresSafeArea())
    }
}
#endif
