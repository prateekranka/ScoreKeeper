import PencilKit
import SwiftUI

private enum ScoreEntryState: Equatable {
    case drawing
    case recognizing(requestID: Int)
    case confirming(value: Int)
    case manual
    case noInk
    case unreadable
}

struct RoundEntryDeckView<Accessory: View>: View {
    let session: GameSession
    var inline = false
    /// Scoreboard layout (canvas "Scoring · Scoreboard"): player bands on the
    /// screen, and the drawing pad in a bottom sheet for one player at a time.
    /// Implies `inline` behaviour: the round saves only from "save round".
    var scoreboard = false
    var onUndo: () -> Void = {}
    /// Optional per-player control shown above the writing surface while that
    /// player's card is on screen (for example Ten Phases' stage control).
    @ViewBuilder var accessory: (Player) -> Accessory
    /// Attempts to save the confirmed round. Returns nil on success (the
    /// presenting cover then dismisses); returns a user-facing message when
    /// the save fails so the deck can stay open with the draft intact.
    let onSubmit: ([UUID: Int]) -> String?
    let onCancel: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var digitWidth: CGFloat = 11

    @State private var currentIndex = 0
    @State private var scores: [UUID: Int] = [:]
    @State private var clearTriggers: [UUID: Int] = [:]
    @State private var entryState: ScoreEntryState = .drawing
    @State private var manualEntry = ""
    @State private var isNegative = false
    @State private var hasInk = false
    @State private var captureTrigger = 0
    @State private var captureEvent = 0
    @State private var capturedImage: UIImage?
    @State private var capturedPreviewImage: UIImage?
    @State private var sourceImage: UIImage?
    @State private var isExiting = false
    @State private var feedbackTrigger = 0
    @State private var warningFeedbackTrigger = 0
    @State private var recognitionRequestID = 0
    @State private var submissionErrorMessage: String?
    @State private var sheetOpen = false

    private var players: [Player] { session.playersInSeatOrder }

    private var player: Player {
        players[currentIndex]
    }

    private var isRecognizing: Bool {
        if case .recognizing(_) = entryState { return true }
        return false
    }

    private var canRecognize: Bool {
        switch entryState {
        case .drawing, .noInk, .unreadable:
            return true
        case .recognizing(_), .confirming(_), .manual:
            return false
        }
    }

    private var canClear: Bool {
        !isRecognizing && !isExiting
    }

    private var canSwitchPlayer: Bool {
        canClear
    }

    private var showsDrawingActions: Bool {
        canRecognize
    }

    var body: some View {
        Group {
            if scoreboard {
                scoreboardContent
            } else {
                GeometryReader { proxy in
                    Group {
                        if dynamicTypeSize.isAccessibilitySize {
                            ScrollView { adaptiveContent(wide: false) }
                                .accessibilityIdentifier("round_deck_accessible_scroll")
                        } else {
                            adaptiveContent(wide: proxy.size.width > proxy.size.height && proxy.size.width >= 600)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
        }
        .background(PipColor.surfacePage.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("round_entry_deck", isEnabled: !scoreboard)
        .sensoryFeedback(.selection, trigger: feedbackTrigger)
        .sensoryFeedback(.warning, trigger: warningFeedbackTrigger)
        .onDisappear { invalidateRecognition() }
        .onChange(of: captureEvent) { _, eventID in handleCaptureEvent(eventID) }
        .alert("couldn’t save round", isPresented: Binding(
            get: { submissionErrorMessage != nil },
            set: { if !$0 { submissionErrorMessage = nil } }
        )) {
            Button("try again") { retrySubmission() }
            Button("ok", role: .cancel) { submissionErrorMessage = nil }
        } message: { Text(submissionErrorMessage ?? "please try again") }
    }

    private func adaptiveContent(wide: Bool) -> some View {
        VStack(spacing: AppTheme.spacingNone) {
            if !inline { header }
            if wide {
                HStack(alignment: .top, spacing: AppTheme.spacingMedium) {
                    VStack(spacing: AppTheme.spacing8) {
                        playerProgressCard
                        Spacer(minLength: 0)
                        footer
                    }
                    playerCard
                }
                .padding(.horizontal, AppTheme.spacing20)
                .padding(.vertical, AppTheme.spacing8)
            } else {
                ScrollView {
                    VStack(spacing: AppTheme.spacingNone) {
                        playerProgressCard
                        playerCard
                    }
                }
                footer
            }
        }
    }

    private var footer: some View {
        HStack(spacing: AppTheme.spacing4) {
            Button { onUndo() } label: {
                Label("undo", systemImage: "arrow.uturn.backward")
                    .frame(minWidth: 88, minHeight: 56)
                    .background(PipColor.surfaceSunken)
            }
            .disabled(session.isComplete || session.sortedRounds.isEmpty || !inline)
            .accessibilityIdentifier("undo_last_round_button")
            Button {
                if scores.count == players.count { submitRetainingDraftOnFailure() }
                else if scores[player.id] == nil { recognizeCurrent() }
                else if let index = players.firstIndex(where: { scores[$0.id] == nil }) { switchPlayer(to: index) }
            } label: {
                Text("save round \(session.currentRoundNumber)")
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(PipColor.accentHighlight)
                    .foregroundStyle(PipColor.textOnHighlight)
            }
            .disabled(isRecognizing || isExiting || entryState == .manual)
            .accessibilityIdentifier("submit_round_button")
        }
        .font(PipFont.font(.subheadline, weight: .bold))
        .foregroundStyle(PipColor.textPrimary)
        .padding(.horizontal, AppTheme.spacing20)
        .background(PipColor.surfaceInverse)
    }

    private var header: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            VStack(alignment: .leading, spacing: AppTheme.spacing2) {
                Text("round \(session.currentRoundNumber)")
                    .font(AppFonts.headline)
                    .foregroundStyle(PipColor.textPrimary)
                    .monospacedDigit()

                Text(session.gameType.displayName)
                    .font(AppFonts.label)
                    .foregroundStyle(PipColor.textLink)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Button {
                    performExit(onCancel)
                } label: {
                    Image(systemName: "xmark")
                        .font(PipFont.font(.headline, weight: .bold))
                        .foregroundStyle(PipColor.textPrimary)
                        .frame(width: 44, height: 44)
                        .appGlass(cornerRadius: AppTheme.cornerRadius22, isInteractive: true)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Cancel")
                .accessibilityIdentifier("round_deck_cancel_button")
        }
        .pipCountRailHeader()
    }

    private var playerProgressCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing4) {
            HStack(alignment: .firstTextBaseline) {
                Text("round \(session.currentRoundNumber)")
                    .font(PipFont.font(.largeTitle, weight: .black))
                    .accessibilityIdentifier(inline ? "inline_round_heading" : "deck_round_heading")
                Spacer()
                Text(session.winCondition == .highestScore ? "highest wins" : "lowest wins")
                    .font(AppFonts.label)
            }
            .foregroundStyle(PipColor.textPrimary)
            .padding(.horizontal, AppTheme.spacing20)
            .background(PipColor.surfacePage)
            HStack {
                Text("tap a player to rewrite")
                Spacer()
                Text("total").frame(width: 45)
                Text("round").lineLimit(1).fixedSize().frame(width: 56)
            }
            .font(AppFonts.label)
            .foregroundStyle(PipColor.textSecondary)
            .padding(.horizontal, AppTheme.spacing20)
            .background(PipColor.surfacePage)
            ForEach(Array(players.enumerated()), id: \.element.id) { index, candidate in
                let tint = [PipColor.tintYellow, PipColor.tintRed, PipColor.tintBlue, PipColor.textOnHighlight, PipColor.tintGreen][index % 5]
                let foreground = tint == PipColor.tintYellow ? PipColor.textOnHighlight : PipColor.textOnAccent
                Button {
                    guard index != currentIndex, canSwitchPlayer else { return }
                    switchPlayer(to: index)
                } label: {
                    HStack(spacing: AppTheme.spacing8) {
                        BauhausPlayerShape(colorIndex: candidate.colorIndex, size: 22)
                            .padding(AppTheme.spacing3)
                            .background(PipColor.textOnAccent, in: Circle())
                        Text(candidate.name.lowercased())
                            .font(PipFont.font(.body, weight: .bold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        if session.rounds.count > 0 && GenericEngine().winners(session: session).contains(candidate.id) {
                            Text("leads").font(PipFont.font(.caption2, weight: .bold))
                                .padding(.horizontal, AppTheme.spacing3).overlay(Rectangle().stroke(foreground, lineWidth: 1))
                        }
                        HStack(spacing: AppTheme.spacingNone) {
                            ForEach(Array(String(candidate.totalScore(in: session)).enumerated()), id: \.offset) { _, digit in
                                Text(String(digit)).frame(width: digitWidth)
                            }
                        }
                            .font(PipFont.font(.subheadline, weight: .black))
                            .minimumScaleFactor(0.6)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(candidate.totalScore(in: session))")
                            .accessibilityIdentifier("running_total_\(candidate.name)")
                            .foregroundStyle(PipColor.textPrimary)
                            .frame(minWidth: 44, minHeight: 44)
                            .background(PipColor.surfacePage, in: Circle())
                        Text(scores[candidate.id].map(String.init) ?? (index == currentIndex ? "writing" : "–"))
                            .font(PipFont.font(.caption, weight: .bold))
                            .lineLimit(1).minimumScaleFactor(0.7).frame(width: 56)
                    }
                    .foregroundStyle(foreground)
                    .padding(.horizontal, AppTheme.spacing20)
                    .padding(.vertical, AppTheme.spacing5)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(tint)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("deck_player_\(candidate.name)")
                .accessibilityValue(index == currentIndex ? "\(index + 1) / \(players.count)" : "")
                .accessibilityLabel("\(candidate.name), total \(candidate.totalScore(in: session)), \(scores[candidate.id].map(String.init) ?? (index == currentIndex ? "writing" : "no round score"))")
            }
        }
    }

    private var playerCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing8) {
            if case .manual = entryState {
                rejectionCard
            } else {
                HStack {
                    Text("round points for \(player.name.lowercased())")
                        .font(PipFont.font(.footnote, weight: .bold))
                    Spacer()
                    Button(isNegative ? "minus ✓" : "minus") { isNegative.toggle() }
                        .buttonStyle(DeckActionStyle())
                        .accessibilityLabel("Negative score")
                        .accessibilityValue(isNegative ? "on" : "off")
                }
                accessory(player)
                writingSurface
                    .frame(minHeight: dynamicTypeSize.isAccessibilitySize ? 240 : 170, idealHeight: 225)
                if case .noInk = entryState { noInkHint }
                if case .unreadable = entryState { unreadableHint }
                if showsDrawingActions { scoreActions }
            }
        }
        .foregroundStyle(PipColor.textPrimary)
        .padding(.horizontal, AppTheme.spacing20)
        .padding(.vertical, AppTheme.spacing12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(PipColor.surfacePage)
        .id(player.id)
    }

    private var unreadableHint: some View {
        HStack(spacing: AppTheme.spacing4) {
            Image("WelcomeDie").resizable().scaledToFit().frame(width: 50, height: 44).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: AppTheme.spacing2) {
                Text("could not read that").font(AppFonts.headline).accessibilityIdentifier("deck_invalid_value")
                Text("write again, or tap type it").font(PipFont.font(.footnote))
            }
        }
    }

    private var entryActionsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AppTheme.spacingSmall))
            : AnyLayout(HStackLayout(spacing: AppTheme.spacingSmall))
    }

    private var writingSurface: some View {
        ZStack {
            ScoreWritingCanvas(
                clearTrigger: clearBinding(for: player),
                captureTrigger: $captureTrigger,
                capturedImage: $capturedImage,
                capturedPreviewImage: $capturedPreviewImage,
                captureEvent: $captureEvent,
                hasInk: $hasInk
            )
            if !hasInk && canRecognize {
                Text(entryState == .unreadable ? "write it once more" : "write the points here")
                    .font(AppFonts.body).foregroundStyle(PipColor.textSecondary).allowsHitTesting(false)
            }
            entryOverlay
        }
        .overlay(Rectangle().stroke(PipColor.borderHairline, lineWidth: 1).allowsHitTesting(false))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Drawing area for \(player.name)'s score")
    }

    private var scoreActions: some View {
        HStack(spacing: AppTheme.spacing4) {
            Button("clear") { clear(for: player) }
                .disabled(!canClear)
                .accessibilityLabel("Clear score")
                .accessibilityIdentifier("deck_clear_\(player.name)")
            Button("type it") { showManualEntry() }
                .disabled(!canRecognize)
                .accessibilityLabel("Type score")
                .accessibilityHint("Opens the typed score field. Enter a number from 0 to 99, then confirm with Use.")
                .accessibilityIdentifier("deck_type_score_button")
            Spacer(minLength: 0)
            Button("read") { recognizeCurrent() }
                .disabled(!canRecognize)
                .accessibilityLabel("Recognize score")
                .accessibilityIdentifier("recognize_score_button")
        }
        .font(PipFont.font(.subheadline, weight: .bold))
        .foregroundStyle(PipColor.textPrimary)
        .buttonStyle(DeckActionStyle())
    }

    @ViewBuilder
    private var entryOverlay: some View {
        switch entryState {
        case .drawing, .noInk, .unreadable:
            EmptyView()
        case .recognizing(_):
            recognizingOverlay
                .transition(.opacity)
        case .confirming(let value):
            confirmation(value: value, image: sourceImage)
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
        case .manual:
            rejectionCard
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
        }
    }

    private var recognizingOverlay: some View {
        VStack(spacing: AppTheme.spacingSmall) {
            ProgressView()
                .controlSize(.large)
                .tint(PipColor.accentPrimary)

            Text("reading your score…")
                .font(AppFonts.headline)
                .foregroundStyle(PipColor.textPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PipColor.surfacePage.opacity(0.94))
        .accessibilityLabel("Reading score")
    }

    private var noInkHint: some View {
        Text("draw the score first")
            .font(PipFont.font(.body, weight: .semibold))
            .foregroundStyle(PipColor.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .transition(.opacity)
            .accessibilityIdentifier("deck_no_ink_hint")
    }

    private func confirmation(value: Int, image: UIImage?) -> some View {
        VStack(spacing: AppTheme.spacingLarge) {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 220, maxHeight: 108)
                    .padding(AppTheme.spacing8)
                    .background(PipColor.textOnAccent, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                            .strokeBorder(PipColor.borderStrong, lineWidth: 1)
                    }
                    .accessibilityLabel("Source drawing")
                    .accessibilityIdentifier("deck_source_thumbnail")
            }

            VStack(spacing: AppTheme.spacing4) {
                Text("\(value)")
                    .font(AppFonts.scoreDisplay)
                    .monospacedDigit()
                    .foregroundStyle(PipColor.textPrimary)
                    .contentTransition(.numericText(value: Double(value)))

                Text("is this right?")
                    .font(AppFonts.headline)
                    .foregroundStyle(PipColor.textPrimary)
            }

            entryActionsLayout {
                Button {
                    redraw()
                } label: {
                    Label("redraw", systemImage: "arrow.counterclockwise")
                        .font(AppFonts.headline)
                        .foregroundStyle(PipColor.textLink)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        .padding(.horizontal, AppTheme.spacingSmall)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                                .strokeBorder(PipColor.borderStrong, lineWidth: 1)
                        }
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Redraw score")
                .accessibilityIdentifier("deck_retry_\(player.name)")

                Button {
                    accept(value)
                } label: {
                    Label("use \(value)", systemImage: "checkmark")
                        .font(AppFonts.headline)
                        .foregroundStyle(PipColor.textOnAccent)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        .padding(.horizontal, AppTheme.spacingSmall)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(PipColor.accentPrimary, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Use \(value)")
                .accessibilityIdentifier("deck_accept_\(player.name)")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: dynamicTypeSize.isAccessibilitySize ? nil : .infinity)
        .background(PipColor.surfacePage.opacity(0.97))
    }

    private var rejectionCard: some View {
        HStack(alignment: .top, spacing: AppTheme.spacingXLarge) {
            VStack(alignment: .leading, spacing: AppTheme.spacing8) {
                HStack {
                    Text("type \(player.name.lowercased())").font(PipFont.font(.footnote, weight: .bold))
                    Spacer()
                    Button("minus") { isNegative.toggle() }.buttonStyle(DeckActionStyle())
                        .accessibilityValue(isNegative ? "on" : "off")
                }
                Text(manualEntry.isEmpty ? "points" : (isNegative ? "−" : "") + manualEntry)
                    .font(AppFonts.body).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .padding(.horizontal, AppTheme.spacing12).overlay(Rectangle().stroke(PipColor.borderHairline, lineWidth: 1))
                    .accessibilityIdentifier("deck_manual_value")
                    .accessibilityLabel("Enter score manually")
                    .accessibilityValue(manualEntry.isEmpty ? "empty" : (isNegative ? "minus " : "") + manualEntry)
                Button("clear") { manualEntry = "" }.buttonStyle(DeckActionStyle())
                    .accessibilityIdentifier("deck_manual_clear")
                Button("write instead") { redraw() }.buttonStyle(DeckActionStyle())
                    .accessibilityIdentifier("deck_retry_\(player.name)")
                    .accessibilityLabel("Redraw score")
            }
            VStack(spacing: AppTheme.spacing4) {
                ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["−", "0", "done"]], id: \.self) { row in
                    HStack(spacing: AppTheme.spacing4) {
                        ForEach(row, id: \.self) { key in
                            Button {
                                if key == "done" { if let value = manualScore { accept(value) } }
                                else if key == "−" { isNegative.toggle() }
                                else if manualEntry.count < 2 { manualEntry += key }
                            } label: {
                                Text(key).frame(maxWidth: .infinity, minHeight: 56).background(PipColor.surfaceCard)
                            }
                            .disabled(key == "done" && manualScore == nil)
                            .accessibilityIdentifier(key == "done" ? "deck_manual_use_\(player.name)" : "deck_key_\(key == "−" ? "minus" : key)")
                            .accessibilityLabel(key == "done" ? (manualScore.map { "Use \($0)" } ?? "Enter a valid score") : key)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .font(PipFont.font(.footnote, weight: .bold))
        .foregroundStyle(PipColor.textPrimary)
    }

    private var manualScore: Int? {
        guard let value = Int(manualEntry), (0...99).contains(value) else { return nil }
        return isNegative ? -value : value
    }

    private func clearBinding(for player: Player) -> Binding<Int> {
        Binding(
            get: { clearTriggers[player.id, default: 0] },
            set: { clearTriggers[player.id] = $0 }
        )
    }

    private func handleCaptureEvent(_ eventID: Int) {
        guard !isExiting,
              case .recognizing(let activeRequestID) = entryState,
              activeRequestID == eventID,
              eventID == recognitionRequestID
        else { return }

        guard let image = capturedImage else {
            entryState = .noInk
            warningFeedbackTrigger &+= 1
            return
        }

        let targetPlayerID = player.id
        let targetIndex = currentIndex
        let requestID = eventID
        let previewImage = capturedPreviewImage

        Task { @MainActor in
            let result = await ScoreRecognizer.recognize(image)

            guard !isExiting,
                  requestID == recognitionRequestID,
                  targetPlayerID == player.id,
                  targetIndex == currentIndex,
                  case .recognizing(let activeRequestID) = entryState,
                  activeRequestID == requestID
            else { return }

            switch result {
            case .success(let value, _):
                sourceImage = previewImage ?? image
                entryState = .confirming(value: isNegative ? -value : value)
                feedbackTrigger &+= 1
            case .noInk:
                entryState = .noInk
                warningFeedbackTrigger &+= 1
            case .unreadable, .error:
                sourceImage = nil
                clearTriggers[player.id, default: 0] += 1
                hasInk = false
                entryState = .unreadable
                warningFeedbackTrigger &+= 1
            }
        }
    }

    private func invalidateRecognition() {
        recognitionRequestID &+= 1
        if isRecognizing {
            entryState = .drawing
        }
    }

    private func clear(for player: Player) {
        guard !isExiting else { return }
        invalidateRecognition()
        clearTriggers[player.id, default: 0] += 1
        scores[player.id] = nil
        capturedImage = nil
        capturedPreviewImage = nil
        sourceImage = nil
        manualEntry = ""
        isNegative = false
        hasInk = false
        entryState = .drawing
    }

    private func showManualEntry() {
        guard !isExiting, canRecognize else { return }
        invalidateRecognition()
        sourceImage = nil
        manualEntry = ""
        entryState = .manual
    }

    private func recognizeCurrent() {
        guard canRecognize, !isExiting else { return }

        recognitionRequestID &+= 1
        let requestID = recognitionRequestID
        capturedImage = nil
        capturedPreviewImage = nil
        sourceImage = nil
        manualEntry = ""
        entryState = .recognizing(requestID: requestID)
        captureTrigger = requestID
    }

    private func redraw() {
        guard !isExiting else { return }
        recognitionRequestID &+= 1
        clearTriggers[player.id, default: 0] += 1
        capturedImage = nil
        capturedPreviewImage = nil
        sourceImage = nil
        manualEntry = ""
        isNegative = false
        hasInk = false
        entryState = .drawing
    }

    private func accept(_ value: Int) {
        switch entryState {
        case .confirming(let confirmedValue):
            guard confirmedValue == value else { return }
        case .manual:
            guard let manualScore, manualScore == value else { return }
        case .drawing, .recognizing(_), .noInk, .unreadable:
            return
        }

        scores[player.id] = value
        recognitionRequestID &+= 1
        capturedImage = nil
        capturedPreviewImage = nil
        sourceImage = nil
        manualEntry = ""
        isNegative = false
        hasInk = false
        entryState = .drawing
        feedbackTrigger &+= 1

        isNegative = false
        hasInk = false
        if let next = nextUnscoredIndex {
            switchPlayer(to: next)
        } else if scoreboard {
            sheetOpen = false
        } else if !inline {
            submitRetainingDraftOnFailure()
        }
    }

    /// Attempts the round save while the deck is still on screen. Only a
    /// successful save lets the deck exit; a failed save keeps this deck (and
    /// every confirmed score) so the round can be retried without re-entering
    /// anything (PC17-003).
    private func submitRetainingDraftOnFailure() {
        guard !isExiting else { return }

        if let message = onSubmit(scores) {
            submissionErrorMessage = message
            warningFeedbackTrigger &+= 1
            return
        }

        invalidateRecognition()
        performExit {}
    }

    private func retrySubmission() {
        submissionErrorMessage = nil
        submitRetainingDraftOnFailure()
    }

    private func switchPlayer(to index: Int) {
        guard players.indices.contains(index),
              index != currentIndex,
              !isExiting
        else { return }

        invalidateRecognition()
        capturedImage = nil
        capturedPreviewImage = nil
        sourceImage = nil
        manualEntry = ""
        isNegative = false
        hasInk = false
        entryState = .drawing

        if reduceMotion {
            currentIndex = index
        } else {
            withAnimation(AppMotion.page) {
                currentIndex = index
            }
        }
    }

    private func performExit(_ completion: @escaping () -> Void) {
        guard !isExiting else { return }
        invalidateRecognition()

        // Lock before completion so a successful save cannot submit twice, with or without motion.
        isExiting = true
        completion()
    }
}

// MARK: - Scoreboard layout (canvas: Scoreboard, Draw Score, Type It, Could Not Read)

extension RoundEntryDeckView {
    /// Player indices in standings order (rank 1 first; ties keep seat order).
    /// Totals change only when a round saves, and a save rebuilds the deck, so
    /// the order is stable while one round is entered.
    var entryOrder: [Int] {
        let totals = players.map { $0.totalScore(in: session) }
        let highest = session.winCondition == .highestScore
        return totals.indices.sorted { lhs, rhs in
            if totals[lhs] != totals[rhs] { return highest ? totals[lhs] > totals[rhs] : totals[lhs] < totals[rhs] }
            return lhs < rhs
        }
    }

    /// Competition rank (1, 1, 3) for the player at `index`.
    func rank(of index: Int) -> Int {
        let totals = players.map { $0.totalScore(in: session) }
        let highest = session.winCondition == .highestScore
        return 1 + totals.filter { highest ? $0 > totals[index] : $0 < totals[index] }.count
    }

    /// The next player without a confirmed score. Scoreboard: the next one in
    /// standings order after the current player. Other layouts: seat order.
    var nextUnscoredIndex: Int? {
        guard scoreboard else {
            return players.firstIndex(where: { scores[$0.id] == nil })
        }
        let order = entryOrder
        let start = (order.firstIndex(of: currentIndex) ?? -1) + 1
        let rotated = Array(order[min(start, order.count)...]) + Array(order[..<min(start, order.count)])
        return rotated.first { scores[players[$0].id] == nil }
    }

    private var leaderIDs: [UUID] {
        session.rounds.isEmpty ? [] : GameEngineFactory.engine(for: session.gameType).winners(session: session)
    }

    private var bandData: [ScoreBandData] {
        let leaders = leaderIDs
        let lastRound = session.sortedRounds.last
        return entryOrder.map { index in
            let candidate = players[index]
            let isLeader = leaders.contains(candidate.id)
            let entry: ScoreBandData.Entry = scores[candidate.id].map { .entered($0) }
                ?? (sheetOpen && index == currentIndex ? .writing : .idle)
            return ScoreBandData(
                id: rank(of: index),
                seat: candidate.colorIndex + 1,
                name: candidate.name.lowercased(),
                total: candidate.totalScore(in: session),
                delta: lastRound?.entries.first { $0.playerID == candidate.id }?.points,
                isLeader: isLeader && leaders.count == 1,
                isTied: isLeader && leaders.count > 1,
                isCollapsed: !isLeader,
                roundLabel: session.rounds.isEmpty ? "no rounds yet" : "round \(session.rounds.count)",
                entry: entry,
                key: candidate.id.uuidString,
                accessibilityID: "deck_player_\(candidate.name)",
                totalAccessibilityID: "running_total_\(candidate.name)"
            )
        }
    }

    private var winRule: String {
        let rule = session.winCondition == .highestScore ? "highest wins" : "lowest wins"
        guard let target = session.targetScore, target > 0 else { return rule }
        return "first to \(target.formatted()) · \(rule)"
    }

    var scoreboardContent: some View {
        VStack(spacing: AppTheme.spacingNone) {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
                    VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                        Text("round \(session.currentRoundNumber)")
                            .font(AppFonts.size(AppFonts.size34, weight: .black, relativeTo: .largeTitle))
                            .tracking(-1)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("inline_round_heading")
                        Text(winRule)
                            .font(AppFonts.size(AppFonts.size15, weight: .medium, relativeTo: .subheadline))
                            .foregroundStyle(PipColor.textSecondary)
                            .accessibilityIdentifier("scoreboard_win_rule")
                    }
                    .foregroundStyle(PipColor.textPrimary)
                    .padding(.horizontal, AppTheme.spacing20)
                    .padding(.top, AppTheme.spacing8)

                    PlayerBandStack(players: bandData, scrolls: false) { band in
                        guard let index = players.firstIndex(where: { $0.id.uuidString == band.key }) else { return }
                        openSheet(for: index)
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Round \(session.currentRoundNumber) running totals")
                    .padding(.horizontal, AppTheme.spacingMedium)
                    .padding(.top, AppTheme.spacingMedium)
                    .padding(.bottom, AppTheme.spacingLarge)
                }
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("scoreboard_screen")
            scoreboardFooter
        }
        .sheet(isPresented: $sheetOpen, onDismiss: closeSheet) {
            entrySheet
        }
    }

    private var scoreboardFooter: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AppTheme.spacing8))
            : AnyLayout(HStackLayout(spacing: AppTheme.spacing8))
        return layout {
            AppActionButton(role: .secondary, action: onUndo) {
                Text("undo")
            }
            .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 104)
            .disabled(session.isComplete || session.sortedRounds.isEmpty || isExiting)
            .accessibilityLabel("Undo last round")
            .accessibilityIdentifier("undo_last_round_button")
            .keyboardShortcut("z", modifiers: .command)

            AppActionButton(role: .primary, action: saveOrContinue) {
                Text("save round \(session.currentRoundNumber)")
            }
            .disabled(isRecognizing || isExiting || entryState == .manual)
            .accessibilityHint(scores.count == players.count ? "" : "Opens score entry for the next player without a score")
            .accessibilityIdentifier("submit_round_button")
            .keyboardShortcut(.return, modifiers: .command)
        }
        .padding(.horizontal, AppTheme.spacing20)
        .padding(.top, AppTheme.spacing12)
        .padding(.bottom, AppTheme.spacing8)
        .background(PipColor.surfacePage)
    }

    /// "save round": saves when every player has a score; otherwise opens the
    /// sheet at the next player without one.
    private func saveOrContinue() {
        if scores.count == players.count {
            submitRetainingDraftOnFailure()
        } else if let index = entryOrder.first(where: { scores[players[$0].id] == nil }) {
            openSheet(for: index)
        }
    }

    private func openSheet(for index: Int) {
        guard canSwitchPlayer, players.indices.contains(index) else { return }
        if index != currentIndex { switchPlayer(to: index) }
        sheetOpen = true
    }

    /// The sheet closes (swipe or "done"): drop any half-finished reading for
    /// the current player. Confirmed scores stay.
    private func closeSheet() {
        if entryState != .drawing || hasInk { redraw() }
    }

    // MARK: Sheet

    private var entrySheet: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                ScrollView { sheetBody }
            } else {
                sheetBody
            }
        }
        .background(PipColor.surfacePage)
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.fraction(0.78), .large])
        .presentationCornerRadius(AppTheme.cornerRadiusLarge)
        .presentationBackground(PipColor.surfacePage)
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(isRecognizing)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("round_entry_sheet")
    }

    private var sheetBody: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing12) {
            VStack(alignment: .leading, spacing: AppTheme.spacing12) {
                sheetHeader
                accessory(player)
                switch entryState {
                case .manual:
                    typeItPanel
                case .unreadable:
                    couldNotReadPanel
                default:
                    drawPanel
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("round_entry_deck")
            Spacer(minLength: 0)
            nextButton
        }
        .foregroundStyle(PipColor.textPrimary)
        .padding(.horizontal, AppTheme.spacingMedium)
        .padding(.top, AppTheme.spacingLarge)
        .padding(.bottom, AppTheme.spacing8)
        .frame(maxWidth: 560, maxHeight: .infinity, alignment: .top)
        .frame(maxWidth: .infinity)
        .id(player.id)
    }

    private var sheetHeader: some View {
        let order = entryOrder
        let position = (order.firstIndex(of: currentIndex) ?? 0) + 1
        return VStack(alignment: .leading, spacing: AppTheme.spacing8) {
            HStack(alignment: .top, spacing: AppTheme.spacing8) {
                PlayerMark(seat: player.colorIndex + 1, size: 32)
                VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
                    Text(player.name.lowercased())
                        .font(AppFonts.size(AppFonts.size17, weight: .heavy, relativeTo: .headline))
                        .accessibilityIdentifier("deck_sheet_player")
                    Text("\(player.totalScore(in: session).formatted()) total")
                        .font(AppFonts.size(AppFonts.size12, weight: .medium, relativeTo: .caption))
                        .foregroundStyle(PipColor.textSecondary)
                }
                Spacer(minLength: AppTheme.spacing8)
                Text("\(position) of \(order.count)")
                    .font(AppFonts.size(AppFonts.size12, weight: .bold, relativeTo: .caption))
                    .foregroundStyle(PipColor.textSecondary)
            }
            HStack(spacing: AppTheme.spacingXSmall) {
                ForEach(order, id: \.self) { index in
                    Circle()
                        .fill(index == currentIndex ? PipColor.accentPrimary
                              : scores[players[index].id] != nil ? PipColor.textPrimary : PipColor.borderPanel)
                        .frame(width: 7, height: 7)
                }
            }
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(position) / \(order.count)")
    }

    private var drawPanel: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing12) {
            sheetPad(placeholder: "write the points here")
            if case .noInk = entryState { noInkHint }
            switch entryState {
            case .confirming(let value):
                confirmRow(value: value)
            default:
                readRow
            }
            buttonRow {
                minusButton
                AppActionButton(role: .secondary) { clear(for: player) } label: { Text("clear") }
                    .disabled(!canClear)
                    .accessibilityLabel("Clear score")
                    .accessibilityIdentifier("deck_clear_\(player.name)")
                AppActionButton(role: .secondary, action: showManualEntry) { Text("type it") }
                    .disabled(!canRecognize)
                    .accessibilityLabel("Type score")
                    .accessibilityHint("Opens number keys. Enter a number from 0 to 99, then tap done.")
                    .accessibilityIdentifier("deck_type_score_button")
            }
        }
    }

    /// Rows of action buttons stack at accessibility text sizes, so no word breaks.
    private var buttonRow: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AppTheme.spacing8))
            : AnyLayout(HStackLayout(spacing: AppTheme.spacing8))
    }

    private var minusButton: some View {
        AppActionButton(role: isNegative ? .ink : .secondary) {
            isNegative.toggle()
        } label: {
            Text("minus")
        }
        .disabled(!canRecognize && entryState != .manual)
        .accessibilityLabel("Negative score")
        .accessibilityValue(isNegative ? "on" : "off")
        .accessibilityIdentifier("deck_minus_toggle")
    }

    private func sheetPad(placeholder: String) -> some View {
        ZStack {
            VStack(spacing: AppTheme.spacingNone) {
                ForEach(0..<3, id: \.self) { _ in
                    Spacer(minLength: 0)
                    Rectangle().fill(PipColor.borderHairline).frame(height: 1)
                }
                Spacer(minLength: 0)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            ScoreWritingCanvas(
                clearTrigger: clearBinding(for: player),
                captureTrigger: $captureTrigger,
                capturedImage: $capturedImage,
                capturedPreviewImage: $capturedPreviewImage,
                captureEvent: $captureEvent,
                hasInk: $hasInk
            )
            .allowsHitTesting(canRecognize)
            if !hasInk && canRecognize {
                Text(placeholder)
                    .font(AppFonts.size(AppFonts.size15, weight: .medium, relativeTo: .subheadline))
                    .foregroundStyle(PipColor.textSecondary)
                    .allowsHitTesting(false)
            }
            if case .recognizing = entryState {
                recognizingOverlay
            }
            if case .confirming = entryState {
                Color.clear
                    .accessibilityElement()
                    .accessibilityLabel("Source drawing")
                    .accessibilityIdentifier("deck_source_thumbnail")
                    .allowsHitTesting(false)
            }
        }
        .frame(minHeight: dynamicTypeSize.isAccessibilitySize ? 240 : 150, idealHeight: 180, maxHeight: 220)
        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                .strokeBorder(PipColor.borderPanel, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Drawing area for \(player.name)'s score")
    }

    private var readRow: some View {
        buttonRow {
            if !dynamicTypeSize.isAccessibilitySize {
                Text(hasInk ? "?" : " ")
                .font(AppFonts.size(AppFonts.size28, weight: .heavy, relativeTo: .title))
                .frame(minWidth: 44, alignment: .leading)
                .accessibilityHidden(true)
            }
            AppActionButton(role: .primary, action: recognizeCurrent) {
                Text("read score")
            }
            .disabled(!canRecognize || isExiting)
            .accessibilityLabel("Recognize score")
            .accessibilityIdentifier("recognize_score_button")
        }
    }

    private func confirmRow(value: Int) -> some View {
        buttonRow {
            Text("\(value < 0 ? "−" : "")\(abs(value))?")
                .font(AppFonts.size(AppFonts.size28, weight: .heavy, relativeTo: .title))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(minWidth: 44, alignment: .leading)
                .accessibilityLabel("Read as \(value). Is this right?")
                .accessibilityIdentifier("deck_confirm_value")
            AppActionButton(role: .primary) { accept(value) } label: { Text("confirm") }
                .accessibilityLabel("Use \(value)")
                .accessibilityIdentifier("deck_accept_\(player.name)")
            AppActionButton(role: .secondary, action: redraw) { Text("redraw") }
                .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 112)
                .accessibilityLabel("Redraw score")
                .accessibilityIdentifier("deck_retry_\(player.name)")
        }
    }

    private var couldNotReadPanel: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing12) {
            Text("could not read that")
                .font(AppFonts.size(AppFonts.size22, weight: .heavy, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                Text("could not read that")
                    .font(AppFonts.size(AppFonts.size15, weight: .bold, relativeTo: .subheadline))
                    .foregroundStyle(PipColor.textDanger)
                Text("write again, or tap type it")
                    .font(AppFonts.size(AppFonts.size13, relativeTo: .footnote))
                    .foregroundStyle(PipColor.textSecondary)
            }
            .padding(AppTheme.spacing12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PipColor.accentDanger.opacity(0.08), in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(PipColor.accentDanger.opacity(0.35), lineWidth: 1)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("deck_invalid_value")
            sheetPad(placeholder: "write it once more")
            if hasInk { readRow }
            buttonRow {
                AppActionButton(role: .secondary) { clear(for: player) } label: { Text("clear") }
                    .disabled(!canClear)
                    .accessibilityLabel("Clear score")
                    .accessibilityIdentifier("deck_clear_\(player.name)")
                AppActionButton(role: .primary, action: showManualEntry) { Text("type it") }
                    .disabled(!canRecognize)
                    .accessibilityLabel("Type score")
                    .accessibilityIdentifier("deck_type_score_button")
            }
        }
    }

    private var typeItPanel: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing12) {
            Text("type it")
                .font(AppFonts.size(AppFonts.size22, weight: .heavy, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            Text(manualEntry.isEmpty ? " " : (isNegative ? "−" : "") + manualEntry)
                .font(AppFonts.size(AppFonts.size28, weight: .heavy, relativeTo: .title))
                .monospacedDigit()
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .trailing)
                .padding(.horizontal, AppTheme.spacingMedium)
                .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                        .strokeBorder(PipColor.borderControl, lineWidth: 1)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Enter score manually")
                .accessibilityValue(manualEntry.isEmpty ? "empty" : (isNegative ? "-" : "") + manualEntry)
                .accessibilityIdentifier("deck_manual_value")
            Grid(horizontalSpacing: AppTheme.spacing8, verticalSpacing: AppTheme.spacing8) {
                ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["minus", "0", "done"]], id: \.self) { row in
                    GridRow {
                        ForEach(row, id: \.self) { key in
                            numberKey(key)
                        }
                    }
                }
            }
            AppActionButton(role: .secondary, action: redraw) { Text("write instead") }
                .accessibilityLabel("Redraw score")
                .accessibilityIdentifier("deck_retry_\(player.name)")
        }
    }

    private func numberKey(_ key: String) -> some View {
        Button {
            switch key {
            case "done": if let value = manualScore { accept(value) }
            case "minus": isNegative.toggle()
            default: if manualEntry.count < 2 { manualEntry += key }
            }
        } label: {
            Text(key)
                .font(AppFonts.size(AppFonts.size17, weight: .bold, relativeTo: .headline))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    key == "minus" && isNegative ? PipColor.surfaceInverse : PipColor.surfaceSunken,
                    in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                )
                .foregroundStyle(key == "minus" && isNegative ? PipColor.textOnInverse : PipColor.textPrimary)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(key == "done" && manualScore == nil)
        .accessibilityIdentifier(key == "done" ? "deck_manual_use_\(player.name)" : "deck_key_\(key)")
        .accessibilityLabel(key == "done" ? (manualScore.map { "Use \($0)" } ?? "Enter a valid score") : key)
        .accessibilityValue(key == "minus" ? (isNegative ? "on" : "off") : "")
    }

    private var nextButton: some View {
        let next = nextUnscoredIndex
        return AppActionButton(role: .primary) {
            if let next {
                switchPlayer(to: next)
            } else {
                sheetOpen = false
            }
        } label: {
            Text(next.map { "next: \(players[$0].name.lowercased())" } ?? "done")
        }
        .disabled(!canSwitchPlayer || players.count < 2 && next != nil)
        .accessibilityIdentifier(next == nil ? "deck_sheet_done" : "deck_sheet_next")
        .keyboardShortcut("]", modifiers: .command)
    }
}

extension RoundEntryDeckView where Accessory == EmptyView {
    /// The deck as every game used to present it: no per-player accessory.
    init(
        session: GameSession,
        inline: Bool = false,
        scoreboard: Bool = false,
        onSubmit: @escaping ([UUID: Int]) -> String?,
        onCancel: @escaping () -> Void,
        onUndo: @escaping () -> Void = {}
    ) {
        self.init(
            session: session,
            inline: inline || scoreboard,
            scoreboard: scoreboard,
            onUndo: onUndo,
            accessory: { _ in EmptyView() },
            onSubmit: onSubmit,
            onCancel: onCancel
        )
    }
}
