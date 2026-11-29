import SwiftUI
import SwiftData

struct GenericScoringView: View {
    @Bindable var session: GameSession
    let showResult: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(NavigationRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var scoreHapticTrigger = 0
    @State private var saveError: String?
    @State private var entryRevision = 0
    @State private var roundSaved: RoundSavedSnapshot?
    @State private var undoToast: UndoToastItem?
    @State private var removedRound: [UUID: Int]?

    var body: some View {
        ZStack {
            RoundEntryDeckView(
                session: session,
                scoreboard: true,
                onSubmit: { submitRound(using: $0) },
                onCancel: { router.goHome() },
                onUndo: undoLastRound
            )
            .id(entryRevision)

            if let roundSaved {
                RoundSavedView(snapshot: roundSaved) {
                    self.roundSaved = nil
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        // Lift the toast above the "undo" / "save round" buttons.
        .undoToast(item: $undoToast, bottomPadding: dynamicTypeSize.isAccessibilitySize ? 160 : 84) { _ in restoreRemovedRound() }
        .task { reconcileOnResume() }
        .sensoryFeedback(.impact, trigger: scoreHapticTrigger)
        .alert("couldn’t save game", isPresented: Binding(
            get: { saveError != nil }, set: { if !$0 { saveError = nil } }
        )) {
            Button("try again") { saveError = nil; reconcileOnResume() }
            Button("ok", role: .cancel) { saveError = nil }
        } message: { Text(saveError ?? "please try again") }
    }

    /// Canvas 09 · States and feedback: undo removes the last round at once and
    /// shows "Round removed · Undo". Undo in the toast saves the same scores again.
    private func undoLastRound() {
        guard !session.isComplete, let lastRound = session.sortedRounds.last else { return }
        let scores = Dictionary(lastRound.entries.map { ($0.playerID, $0.points) }, uniquingKeysWith: { first, _ in first })
        modelContext.delete(lastRound)
        do {
            try modelContext.save()
            entryRevision += 1
            removedRound = scores
            undoToast = UndoToastItem(message: "Round removed")
        } catch {
            let message = error.localizedDescription
            modelContext.rollback()
            saveError = message
        }
    }

    private func restoreRemovedRound() {
        guard let scores = removedRound else { return }
        removedRound = nil
        do {
            try GenericRoundPersistence.submit(session: session, scores: scores, context: modelContext)
        } catch {
            saveError = error.localizedDescription
            return
        }
        entryRevision += 1
        if session.isComplete { showResult() }
    }

    /// Returns nil after a successful save (the deck then dismisses); returns
    /// a user-facing message when the round cannot be saved, so the deck can
    /// stay open with the confirmed scores intact (PC17-003).
    private func submitRound(using roundScores: [UUID: Int]) -> String? {
        let before = RoundSavedSnapshot.Standing.capture(session)
        let roundNumber = session.currentRoundNumber
        do {
            try GenericRoundPersistence.submit(session: session, scores: roundScores, context: modelContext) { context in
                #if DEBUG
                try RoundSaveFailureSeam.throwIfArmed()
                #endif
                try context.save()
            }
        } catch {
            return error.localizedDescription
        }
        scoreHapticTrigger += 1
        entryRevision += 1
        removedRound = nil
        undoToast = nil
        if session.isComplete {
            showResult()
        } else {
            roundSaved = RoundSavedSnapshot(roundNumber: roundNumber, session: session, before: before, points: roundScores)
        }
        return nil
    }

    private func reconcileOnResume() {
        do {
            try GenericRoundPersistence.reconcile(session: session, context: modelContext)
            if session.isComplete { showResult() }
        } catch {
            saveError = error.localizedDescription
        }
    }

}

// MARK: - Round saved · Rank shift (canvas frame DdUtr7IVam)

struct RoundSavedSnapshot: Identifiable {
    struct Standing {
        let total: Int
        let rank: Int

        static func capture(_ session: GameSession) -> [UUID: Standing] {
            let totals = Dictionary(uniqueKeysWithValues: session.players.map { ($0.id, $0.totalScore(in: session)) })
            let highest = session.winCondition == .highestScore
            return totals.mapValues { total in
                Standing(total: total, rank: 1 + totals.values.filter { highest ? $0 > total : $0 < total }.count)
            }
        }
    }

    struct Row: Identifiable {
        let id: UUID
        let name: String
        let seat: Int
        let oldTotal: Int
        let newTotal: Int
        let points: Int
        let oldRank: Int
        let newRank: Int
        let seatOrder: Int
    }

    let id = UUID()
    let roundNumber: Int
    let rows: [Row]

    init(roundNumber: Int, session: GameSession, before: [UUID: Standing], points: [UUID: Int]) {
        self.roundNumber = roundNumber
        let after = Standing.capture(session)
        rows = session.playersInSeatOrder.enumerated().map { order, player in
            Row(
                id: player.id,
                name: player.name.lowercased(),
                seat: player.colorIndex + 1,
                oldTotal: before[player.id]?.total ?? 0,
                newTotal: after[player.id]?.total ?? 0,
                points: points[player.id] ?? 0,
                oldRank: before[player.id]?.rank ?? 1,
                newRank: after[player.id]?.rank ?? 1,
                seatOrder: order
            )
        }
    }

    func ordered(settled: Bool) -> [Row] {
        rows.sorted {
            let lhs = settled ? $0.newRank : $0.oldRank
            let rhs = settled ? $1.newRank : $1.oldRank
            return lhs == rhs ? $0.seatOrder < $1.seatOrder : lhs < rhs
        }
    }

    /// Leaders only count once someone has points.
    func leaders(settled: Bool) -> [UUID] {
        let totals = rows.map { settled ? $0.newTotal : $0.oldTotal }
        guard totals.contains(where: { $0 != 0 }) else { return [] }
        return rows.filter { (settled ? $0.newRank : $0.oldRank) == 1 }.map(\.id)
    }
}

/// After "save round": the cards start in the old order with the old totals,
/// then the totals change, the up/down badges show, and the cards move to the
/// new order. Tap a card to settle at once; tap again to go back to the
/// scoreboard. Reduce Motion: the settled state fades in.
struct RoundSavedView: View {
    let snapshot: RoundSavedSnapshot
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showsNewTotals = false
    @State private var settled = false
    @State private var animation: Task<Void, Never>?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
                VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                    Text("round saved")
                        .font(AppFonts.size(AppFonts.size34, weight: .black, relativeTo: .largeTitle))
                        .tracking(-1)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("round_saved_title")
                    Text(settled ? "tap a card to go back" : "tap a card to settle")
                        .font(AppFonts.size(AppFonts.size15, weight: .medium, relativeTo: .subheadline))
                        .foregroundStyle(PipColor.textSecondary)
                }
                .padding(.horizontal, AppTheme.spacingLarge)
                .padding(.top, AppTheme.spacing8)
                .padding(.bottom, AppTheme.spacingMedium)

                VStack(spacing: AppTheme.spacing7) {
                    ForEach(snapshot.ordered(settled: settled)) { row in
                        card(row)
                    }
                }
                .padding(.horizontal, AppTheme.spacingMedium)

                Text("round \(snapshot.roundNumber) · scores settled after the save")
                    .font(AppFonts.size(AppFonts.size15, weight: .medium, relativeTo: .subheadline))
                    .foregroundStyle(PipColor.textSecondary)
                    .padding(.horizontal, AppTheme.spacingLarge)
                    .padding(.vertical, AppTheme.spacing20)
            }
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(PipColor.textPrimary)
        .background(PipColor.surfacePage.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("round_saved_screen")
        .onAppear(perform: start)
        .onDisappear { animation?.cancel() }
    }

    private func card(_ row: RoundSavedSnapshot.Row) -> some View {
        let leaders = snapshot.leaders(settled: settled)
        let isLeader = leaders.contains(row.id)
        let tied = isLeader && leaders.count > 1
        let change = row.oldRank - row.newRank
        let total = showsNewTotals ? row.newTotal : row.oldTotal
        return Button(action: tap) {
            VStack(alignment: .leading, spacing: AppTheme.spacing8) {
                HStack(spacing: AppTheme.spacing8) {
                    PlayerMark(seat: row.seat, size: 22)
                    Text(row.name)
                        .font(AppFonts.size(AppFonts.size20, weight: .heavy, relativeTo: .title3))
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    Spacer(minLength: AppTheme.spacing8)
                    if isLeader {
                        Text(tied ? "tied" : "leads")
                            .font(AppFonts.size(AppFonts.size12, weight: .bold, relativeTo: .caption))
                            .foregroundStyle(PipColor.textOnInverse)
                            .padding(.horizontal, AppTheme.spacing8)
                            .padding(.vertical, AppTheme.spacing4)
                            .background(PipColor.surfaceInverse)
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: AppTheme.spacing8) {
                    Text(total.formatted())
                        .font(AppFonts.size(AppFonts.size34, weight: .heavy, relativeTo: .largeTitle))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(total)))
                    if showsNewTotals {
                        Text("\(row.points < 0 ? "−" : "+")\(abs(row.points))")
                            .font(AppFonts.size(AppFonts.size12, weight: .heavy, relativeTo: .caption))
                    }
                    Spacer(minLength: 0)
                    if showsNewTotals && change != 0 {
                        Label(change > 0 ? "up \(change)" : "down \(-change)", systemImage: change > 0 ? "arrow.up" : "arrow.down")
                            .font(AppFonts.size(AppFonts.size12, weight: .heavy, relativeTo: .caption))
                            .foregroundStyle(change > 0 ? PipColor.textOnAccent : PipColor.textPrimary)
                            .padding(.horizontal, AppTheme.spacing8)
                            .padding(.vertical, AppTheme.spacing5)
                            .background(change > 0 ? PipColor.accentPrimary : PipColor.surfaceSunken)
                            .transition(.opacity)
                    }
                }
            }
            .padding(AppTheme.spacing14)
            .frame(maxWidth: .infinity, minHeight: 105, alignment: .topLeading)
            .background(isLeader ? PipColor.accentHighlight : PipColor.surfaceCard,
                        in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                    .strokeBorder(PipColor.borderPanel, lineWidth: 1)
            }
            .foregroundStyle(isLeader ? PipColor.textOnHighlight : PipColor.textPrimary)
            .shadow(color: PipColor.shadowCard.opacity(0.42), radius: 0, x: 2, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(row, isLeader: isLeader, tied: tied, change: change))
        .accessibilityHint(settled ? "Goes back to the scoreboard" : "Shows the new order now")
        .accessibilityIdentifier("round_saved_card_\(row.name)")
    }

    private func accessibilityText(_ row: RoundSavedSnapshot.Row, isLeader: Bool, tied: Bool, change: Int) -> String {
        var parts = [row.name, "\(row.newTotal)", "\(row.points < 0 ? "minus" : "plus") \(abs(row.points)) this round"]
        if change > 0 { parts.append("up \(change)") }
        if change < 0 { parts.append("down \(-change)") }
        if isLeader { parts.append(tied ? "tied for the lead" : "leads") }
        return parts.joined(separator: ", ")
    }

    private func start() {
        if reduceMotion {
            showsNewTotals = true
            settled = true
            return
        }
        animation = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            withAnimation(AppMotion.state) { showsNewTotals = true }
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            withAnimation(AppMotion.page) { settled = true }
        }
    }

    private func tap() {
        if settled {
            onDone()
        } else {
            animation?.cancel()
            withAnimation(reduceMotion ? AppMotion.fade : AppMotion.state) {
                showsNewTotals = true
                settled = true
            }
        }
    }
}

@MainActor
enum GenericRoundPersistence {
    static func submit(
        session: GameSession,
        scores: [UUID: Int],
        context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        guard session.gameType == .generic, !session.isComplete else {
            throw NSError(domain: "RoundPersistence", code: 1, userInfo: [NSLocalizedDescriptionKey: "this game is already complete or is not a scoreboard game"])
        }
        guard !session.players.isEmpty, session.players.allSatisfy({ scores[$0.id] != nil }) else {
            throw NSError(domain: "RoundPersistence", code: 2, userInfo: [NSLocalizedDescriptionKey: "every player needs a confirmed score before this round can save"])
        }
        let autosaveEnabled = context.autosaveEnabled
        context.autosaveEnabled = false
        defer { context.autosaveEnabled = autosaveEnabled }
        let originalRounds = session.rounds
        let completion = (session.isComplete, session.completedAt, session.winnerID)
        let round = Round(roundNumber: session.currentRoundNumber)
        round.entries = session.players.map { player in
            ScoreEntry(playerID: player.id, points: scores[player.id]!)
        }
        context.insert(round)
        round.session = session
        session.rounds = originalRounds + [round]
        completeIfQualified(session)
        do {
            try save(context)
        } catch {
            session.isComplete = completion.0
            session.completedAt = completion.1
            session.winnerID = completion.2
            session.rounds = originalRounds
            round.session = nil
            for entry in round.entries { context.delete(entry) }
            context.delete(round)
            throw error
        }
    }

    static func reconcile(
        session: GameSession,
        context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        guard session.gameType == .generic, !session.isComplete, GenericEngine().isGameOver(session: session) else { return }
        let autosaveEnabled = context.autosaveEnabled
        context.autosaveEnabled = false
        defer { context.autosaveEnabled = autosaveEnabled }
        let completion = (session.isComplete, session.completedAt, session.winnerID)
        completeIfQualified(session)
        do {
            try save(context)
        } catch {
            session.isComplete = completion.0
            session.completedAt = completion.1
            session.winnerID = completion.2
            throw error
        }
    }

    private static func completeIfQualified(_ session: GameSession) {
        guard GenericEngine().isGameOver(session: session) else { return }
        session.isComplete = true
        session.completedAt = session.completedAt ?? session.sortedRounds.last?.createdAt
        session.winnerID = GenericEngine().winners(session: session).first
    }
}

#if DEBUG
/// UI-test seam: launching with `-fail-first-round-save` makes the next
/// round save fail exactly once, so the deck's draft-retention path can be
/// exercised on a disposable simulator. It is compiled out of release
/// builds and never touches a real save path unless the argument is present.
@MainActor
enum RoundSaveFailureSeam {
    private static var remainingFailures = ProcessInfo.processInfo.arguments.contains("-fail-first-round-save") ? 1 : 0

    static func throwIfArmed() throws {
        guard remainingFailures > 0 else { return }
        remainingFailures -= 1
        throw NSError(
            domain: "PipCountTestSeam",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "simulated save failure (ui-test seam)"]
        )
    }
}
#endif
