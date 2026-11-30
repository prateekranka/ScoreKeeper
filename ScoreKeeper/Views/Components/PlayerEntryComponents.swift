import SwiftUI

struct SetupPlayerHeader: View {
    let gameType: GameType

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing4) {
            Text(gameType.displayName)
                .font(PipFont.font(.subheadline))
            Text("add players")
                .font(AppFonts.hero)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(PipColor.textOnAccent)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SavedPlayersBar: View {
    let names: [String]
    let cleanedNames: [String]
    let onTap: ([String]) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            AppSectionHeader(
                title: "your crew",
                systemImage: "person.crop.circle.badge.plus"
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppTheme.spacingSmall) {
                    ForEach(names, id: \.self) { name in
                        let alreadyAdded = cleanedNames.contains { $0.caseInsensitiveCompare(name) == .orderedSame }
                        Button {
                            onTap([name])
                        } label: {
                            PaperChip(isSelected: alreadyAdded) {
                                Label(name, systemImage: alreadyAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                            }
                        }
                        .buttonStyle(PressableButtonStyle())
                        .disabled(alreadyAdded)
                    }
                }
            }
        }
        .padding(AppTheme.spacing12)
        .background(PipColor.surfaceCard)
    }
}

struct PlayerNameFields: View {
    @Binding var playerNames: [String]
    var focusedIndex: FocusState<Int?>.Binding
    let gameType: GameType
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
            HStack {
                VStack(alignment: .leading, spacing: AppTheme.spacing3) {
                    Text("your crew · \(playerNames.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count) players")
                        .font(PipFont.font(.footnote, weight: .bold))
                        .foregroundStyle(PipColor.textOnAccent)
                    Text("tap a name to edit a player")
                        .font(AppFonts.label)
                        .foregroundStyle(PipColor.textOnAccent)
                }

                Spacer()

                Text("\(playerNames.count)")
                    .font(AppFonts.scoreSmall)
                    .monospacedDigit()
                    .foregroundStyle(PipColor.textPrimary)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: AppTheme.spacingXSmall)], spacing: AppTheme.spacingXSmall) {
                ForEach(playerNames.indices, id: \.self) { index in
                    PlayerNameRow(
                        name: $playerNames[index],
                        index: index,
                        canRemove: playerNames.count > 2,
                        focusedIndex: focusedIndex,
                        onRemove: { removePlayer(at: index) }
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    private func removePlayer(at index: Int) {
        if reduceMotion {
            _ = playerNames.remove(at: index)
        } else {
            withAnimation(AppMotion.state) {
                _ = playerNames.remove(at: index)
            }
        }
    }
}

struct PlayerNameRow: View {
    @Binding var name: String
    let index: Int
    let canRemove: Bool
    var focusedIndex: FocusState<Int?>.Binding
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            PlayerBadge(
                name: name.isEmpty ? "\(index + 1)" : name,
                colorIndex: index,
                size: .small,
                showName: false
            )

            AppTextField("player \(index + 1)", text: $name, style: .playerName) {
                $0.autocorrectionDisabled().focused(focusedIndex, equals: index)
            }
                .accessibilityIdentifier("player_name_field_\(index)")

            if canRemove {
                Button("remove player", systemImage: "minus.circle", action: onRemove)
                    .labelStyle(.iconOnly)
                    .font(PipFont.font(.title3))
                    .foregroundStyle(PipColor.textPrimary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityIdentifier("remove_player_\(index)_button")
            }
        }
        .padding(.horizontal, AppTheme.spacing8)
        .frame(minHeight: 48)
        .background(PipColor.surfaceCard)
    }
}

struct AddPlayerControls: View {
    let gameType: GameType
    let playerCount: Int
    let onAdd: () -> Void
    let onRoster: () -> Void

    var body: some View {
        VStack(spacing: AppTheme.spacingSmall) {
            if playerCount < gameType.maxPlayers {
                controlButton(
                    title: "add player",
                    systemImage: "plus",
                    tone: .blue,
                    action: onAdd
                )
                .accessibilityIdentifier("add_player_button")
            }

            controlButton(
                title: "from roster",
                systemImage: "person.2.fill",
                tone: .yellow,
                action: onRoster
            )
            .accessibilityIdentifier("roster_button")
        }
        .frame(maxWidth: .infinity)
    }

    private func controlButton(
        title: String,
        systemImage: String,
        tone: PipTint,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: systemImage)
                    .font(PipFont.font(.headline, weight: .bold))
                    .foregroundStyle(PipColor.textOn(tone.color))
                    .frame(width: 38, height: 38)
                    .background(tone.color, in: Circle())

                Text(title)
                Spacer()
                Image(systemName: "arrow.right")
            }
            .font(PipFont.font(.body, weight: .bold))
            .foregroundStyle(PipColor.textPrimary)
            .padding(.horizontal, AppTheme.spacingMedium)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 66)
            .background(PipColor.surfaceCard)
        }
        .buttonStyle(PressableButtonStyle())
    }
}

#if DEBUG
#Preview("Player setup header") {
    SetupPlayerHeader(gameType: .generic).padding(AppTheme.spacingMedium).background(PipColor.tintBlue)
}

#Preview("Saved players bar") {
    SavedPlayersBar(names: ["Maya", "Leo"], cleanedNames: ["Maya"], onTap: { _ in })
}

#Preview("Player name fields") {
    @Previewable @FocusState var focused: Int?
    PlayerNameFields(playerNames: .constant(["Maya", GalleryFixture.multilingualName]), focusedIndex: $focused, gameType: .generic)
        .padding(AppTheme.spacingMedium).background(PipColor.tintBlue)
}

#Preview("Player name row") {
    @Previewable @FocusState var focused: Int?
    PlayerNameRow(name: .constant(""), index: 0, canRemove: true, focusedIndex: $focused) {}
}

#Preview("Add player controls") {
    AddPlayerControls(gameType: .generic, playerCount: 15, onAdd: {}, onRoster: {})
}
#endif
