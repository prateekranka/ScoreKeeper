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

    private var player: Player {
        session.players[currentIndex]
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
        .background(ClubhouseTheme.paper.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("round_entry_deck")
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
        VStack(spacing: 0) {
            if !inline { header }
            if wide {
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 8) {
                        playerProgressCard
                        Spacer(minLength: 0)
                        footer
                    }
                    playerCard
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        playerProgressCard
                        playerCard
                    }
                }
                footer
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 4) {
            Button { onUndo() } label: {
                Label("undo", systemImage: "arrow.uturn.backward")
                    .frame(minWidth: 88, minHeight: 56)
                    .background(ClubhouseTheme.paperSunken)
            }
            .disabled(session.sortedRounds.isEmpty || !inline)
            .accessibilityIdentifier("undo_last_round_button")
            Button {
                if scores.count == session.players.count { submitRetainingDraftOnFailure() }
                else if scores[player.id] == nil { recognizeCurrent() }
                else if let index = session.players.firstIndex(where: { scores[$0.id] == nil }) { switchPlayer(to: index) }
            } label: {
                Text("save round \(session.currentRoundNumber)")
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(ClubhouseTheme.yellow)
                    .foregroundStyle(Color.black)
            }
            .disabled(isRecognizing || isExiting || entryState == .manual)
            .accessibilityIdentifier("submit_round_button")
        }
        .font(MallowFont.font(.subheadline, weight: .bold))
        .foregroundStyle(ClubhouseTheme.ink)
        .padding(.horizontal, 20)
        .background(ClubhouseTheme.ink)
    }

    private var header: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            VStack(alignment: .leading, spacing: 2) {
                Text("round \(session.currentRoundNumber)")
                    .font(AppFonts.headline)
                    .foregroundStyle(ClubhouseTheme.ink)
                    .monospacedDigit()

                Text(session.gameType.displayName)
                    .font(AppFonts.label)
                    .foregroundStyle(ClubhouseTheme.blue)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Button {
                    performExit(onCancel)
                } label: {
                    Image(systemName: "xmark")
                        .font(MallowFont.font(.headline, weight: .bold))
                        .foregroundStyle(ClubhouseTheme.ink)
                        .frame(width: 44, height: 44)
                        .appGlass(cornerRadius: 22, isInteractive: true)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Cancel")
                .accessibilityIdentifier("round_deck_cancel_button")
        }
        .pipCountRailHeader()
    }

    private var playerProgressCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("round \(session.currentRoundNumber)")
                    .font(MallowFont.font(.largeTitle, weight: .black))
                    .accessibilityIdentifier(inline ? "inline_round_heading" : "deck_round_heading")
                Spacer()
                Text(session.winCondition == .highestScore ? "highest wins" : "lowest wins")
                    .font(AppFonts.label)
            }
            .foregroundStyle(ClubhouseTheme.ink)
            .padding(.horizontal, 20)
            .background(ClubhouseTheme.paper)
            HStack {
                Text("tap a player to rewrite")
                Spacer()
                Text("total").frame(width: 45)
                Text("round").lineLimit(1).fixedSize().frame(width: 56)
            }
            .font(AppFonts.label)
            .foregroundStyle(ClubhouseTheme.inkMuted)
            .padding(.horizontal, 20)
            .background(ClubhouseTheme.paper)
            ForEach(Array(session.players.enumerated()), id: \.element.id) { index, candidate in
                let tint = [ClubhouseTheme.yellow, ClubhouseTheme.red, ClubhouseTheme.blue, Color.black, ClubhouseTheme.green][index % 5]
                let foreground = tint == ClubhouseTheme.yellow ? ClubhouseTheme.onYellow : ClubhouseTheme.onPrimary
                Button {
                    guard index != currentIndex, canSwitchPlayer else { return }
                    switchPlayer(to: index)
                } label: {
                    HStack(spacing: 8) {
                        BauhausPlayerShape(colorIndex: candidate.colorIndex, size: 22)
                            .padding(3)
                            .background(Color.white, in: Circle())
                        Text(candidate.name.lowercased())
                            .font(MallowFont.font(.body, weight: .bold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        if session.rounds.count > 0 && GenericEngine().winners(session: session).contains(candidate.id) {
                            Text("leads").font(MallowFont.font(.caption2, weight: .bold))
                                .padding(.horizontal, 3).overlay(Rectangle().stroke(foreground, lineWidth: 1))
                        }
                        HStack(spacing: 0) {
                            ForEach(Array(String(candidate.totalScore(in: session)).enumerated()), id: \.offset) { _, digit in
                                Text(String(digit)).frame(width: digitWidth)
                            }
                        }
                            .font(MallowFont.font(.subheadline, weight: .black))
                            .minimumScaleFactor(0.6)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(candidate.totalScore(in: session))")
                            .accessibilityIdentifier("running_total_\(candidate.name)")
                            .foregroundStyle(ClubhouseTheme.ink)
                            .frame(minWidth: 44, minHeight: 44)
                            .background(ClubhouseTheme.paper, in: Circle())
                        Text(scores[candidate.id].map(String.init) ?? (index == currentIndex ? "writing" : "–"))
                            .font(MallowFont.font(.caption, weight: .bold))
                            .lineLimit(1).minimumScaleFactor(0.7).frame(width: 56)
                    }
                    .foregroundStyle(foreground)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(tint)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("deck_player_\(candidate.name)")
                .accessibilityValue(index == currentIndex ? "\(index + 1) / \(session.players.count)" : "")
                .accessibilityLabel("\(candidate.name), total \(candidate.totalScore(in: session)), \(scores[candidate.id].map(String.init) ?? (index == currentIndex ? "writing" : "no round score"))")
            }
        }
    }

    private var playerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if case .manual = entryState {
                rejectionCard
            } else {
                HStack {
                    Text("round points for \(player.name.lowercased())")
                        .font(MallowFont.font(.footnote, weight: .bold))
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
        .foregroundStyle(ClubhouseTheme.ink)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ClubhouseTheme.paper)
        .id(player.id)
    }

    private var unreadableHint: some View {
        HStack(spacing: 4) {
            Image("WelcomeDie").resizable().scaledToFit().frame(width: 50, height: 44).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("could not read that").font(AppFonts.headline).accessibilityIdentifier("deck_invalid_value")
                Text("write again, or tap type it").font(MallowFont.font(.footnote))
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
                    .font(AppFonts.body).foregroundStyle(ClubhouseTheme.inkMuted).allowsHitTesting(false)
            }
            entryOverlay
        }
        .overlay(Rectangle().stroke(ClubhouseTheme.rule, lineWidth: 1).allowsHitTesting(false))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Drawing area for \(player.name)'s score")
    }

    private var scoreActions: some View {
        HStack(spacing: 4) {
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
        .font(MallowFont.font(.subheadline, weight: .bold))
        .foregroundStyle(ClubhouseTheme.ink)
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
                .tint(ClubhouseTheme.blue)

            Text("reading your score…")
                .font(AppFonts.headline)
                .foregroundStyle(ClubhouseTheme.ink)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ClubhouseTheme.paper.opacity(0.94))
        .accessibilityLabel("Reading score")
    }

    private var noInkHint: some View {
        Text("draw the score first")
            .font(MallowFont.font(.body, weight: .semibold))
            .foregroundStyle(ClubhouseTheme.inkMuted)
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
                    .padding(8)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                            .strokeBorder(ClubhouseTheme.ruleStrong, lineWidth: 1)
                    }
                    .accessibilityLabel("Source drawing")
                    .accessibilityIdentifier("deck_source_thumbnail")
            }

            VStack(spacing: 4) {
                Text("\(value)")
                    .font(AppFonts.scoreDisplay)
                    .monospacedDigit()
                    .foregroundStyle(ClubhouseTheme.ink)
                    .contentTransition(.numericText(value: Double(value)))

                Text("is this right?")
                    .font(AppFonts.headline)
                    .foregroundStyle(ClubhouseTheme.ink)
            }

            entryActionsLayout {
                Button {
                    redraw()
                } label: {
                    Label("redraw", systemImage: "arrow.counterclockwise")
                        .font(AppFonts.headline)
                        .foregroundStyle(ClubhouseTheme.blue)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        .padding(.horizontal, AppTheme.spacingSmall)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(ClubhouseTheme.paperCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                                .strokeBorder(ClubhouseTheme.ruleStrong, lineWidth: 1)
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
                        .foregroundStyle(ClubhouseTheme.onPrimary)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        .padding(.horizontal, AppTheme.spacingSmall)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(ClubhouseTheme.blue, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Use \(value)")
                .accessibilityIdentifier("deck_accept_\(player.name)")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: dynamicTypeSize.isAccessibilitySize ? nil : .infinity)
        .background(ClubhouseTheme.paper.opacity(0.97))
    }

    private var rejectionCard: some View {
        HStack(alignment: .top, spacing: 32) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("type \(player.name.lowercased())").font(MallowFont.font(.footnote, weight: .bold))
                    Spacer()
                    Button("minus") { isNegative.toggle() }.buttonStyle(DeckActionStyle())
                        .accessibilityValue(isNegative ? "on" : "off")
                }
                Text(manualEntry.isEmpty ? "points" : (isNegative ? "−" : "") + manualEntry)
                    .font(AppFonts.body).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .padding(.horizontal, 12).overlay(Rectangle().stroke(ClubhouseTheme.rule, lineWidth: 1))
                    .accessibilityIdentifier("deck_manual_value")
                    .accessibilityLabel("Enter score manually")
                    .accessibilityValue(manualEntry.isEmpty ? "empty" : (isNegative ? "minus " : "") + manualEntry)
                Button("clear") { manualEntry = "" }.buttonStyle(DeckActionStyle())
                    .accessibilityIdentifier("deck_manual_clear")
                Button("write instead") { redraw() }.buttonStyle(DeckActionStyle())
                    .accessibilityIdentifier("deck_retry_\(player.name)")
                    .accessibilityLabel("Redraw score")
            }
            VStack(spacing: 4) {
                ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["−", "0", "done"]], id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(row, id: \.self) { key in
                            Button {
                                if key == "done" { if let value = manualScore { accept(value) } }
                                else if key == "−" { isNegative.toggle() }
                                else if manualEntry.count < 2 { manualEntry += key }
                            } label: {
                                Text(key).frame(maxWidth: .infinity, minHeight: 56).background(ClubhouseTheme.paperCard)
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
        .font(MallowFont.font(.footnote, weight: .bold))
        .foregroundStyle(ClubhouseTheme.ink)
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
        if let next = session.players.firstIndex(where: { scores[$0.id] == nil }) {
            switchPlayer(to: next)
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
        guard session.players.indices.contains(index),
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

        if reduceMotion {
            completion()
            return
        }

        // Animate the deck out, but tear down the presenting cover FIRST.
        // Dismissing from inside a deferred Task used to leave an empty
        // full-screen presentation window installed above the app, which then
        // swallowed every subsequent touch on the underlying screen.
        isExiting = true
        completion()
    }
}

extension RoundEntryDeckView where Accessory == EmptyView {
    /// The deck as every game used to present it: no per-player accessory.
    init(
        session: GameSession,
        inline: Bool = false,
        onSubmit: @escaping ([UUID: Int]) -> String?,
        onCancel: @escaping () -> Void,
        onUndo: @escaping () -> Void = {}
    ) {
        self.init(
            session: session,
            inline: inline,
            onUndo: onUndo,
            accessory: { _ in EmptyView() },
            onSubmit: onSubmit,
            onCancel: onCancel
        )
    }
}

private struct DeckActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .frame(minWidth: 44, minHeight: 44)
            .background(ClubhouseTheme.paperSunken)
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
