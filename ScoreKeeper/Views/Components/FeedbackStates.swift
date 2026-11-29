import SwiftUI
import UIKit

// Feedback states from the canvas page "09 · States and feedback":
// UndoToast, LoadingState, EmptyState and ErrorState. Values follow each
// canvas component's CSS; the comments name the canvas tokens.

// MARK: - UndoToast

/// A short confirmation with an Undo button, shown after an action that can be
/// reversed, in place of an "Are you sure?" dialog.
///
/// Canvas: `UndoToast(message, action)`. Ink background (--text-primary),
/// paper text (--surface-page), 15 pt semibold, radius 18, padding 8 × 16, and
/// a 44 pt Undo button. VoiceOver announces the message once.
struct UndoToast: View {
    let message: String
    var actionTitle = "Undo"
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.spacing4))
            : AnyLayout(HStackLayout(spacing: AppTheme.spacing12))

        layout {
            Text(message)
                .font(AppFonts.size(AppFonts.size15, weight: .semibold, relativeTo: .subheadline))
                .lineSpacing(15 * 0.3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: action) {
                Text(actionTitle)
                    .font(AppFonts.size(AppFonts.size15, weight: .bold, relativeTo: .subheadline))
                    .padding(.horizontal, AppTheme.spacing12)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("undo_toast_action")
        }
        .foregroundStyle(PipColor.surfacePage)
        .padding(.vertical, AppTheme.spacing8)
        .padding(.horizontal, AppTheme.spacingMedium)
        .background(PipColor.surfaceInverse, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("undo_toast")
    }
}

/// What an `UndoToast` shows. Give each new toast a new value, so a second
/// action restarts the timer.
struct UndoToastItem: Identifiable, Equatable {
    let id = UUID()
    let message: String
    var actionTitle = "Undo"

    static func == (lhs: UndoToastItem, rhs: UndoToastItem) -> Bool { lhs.id == rhs.id }
}

private struct UndoToastPresenter: ViewModifier {
    @Binding var item: UndoToastItem?
    var bottomPadding: CGFloat = AppTheme.spacing8
    let onUndo: (UndoToastItem) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds before the toast closes. VoiceOver users get more time to reach Undo.
    private var visibleSeconds: Double {
        UIAccessibility.isVoiceOverRunning ? 10 : 6
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let item {
                    UndoToast(message: item.message, actionTitle: item.actionTitle) {
                        onUndo(item)
                        close()
                    }
                    .padding(.horizontal, AppTheme.spacingMedium)
                    .padding(.bottom, bottomPadding)
                    .transition(transition)
                    .zIndex(40) // canvas --pc-layer-toast
                    .task(id: item.id) {
                        AccessibilityNotification.Announcement(item.message).post()
                        try? await Task.sleep(for: .seconds(visibleSeconds))
                        guard !Task.isCancelled else { return }
                        close()
                    }
                }
            }
            .animation(reduceMotion ? AppMotion.fade : AppMotion.state, value: item?.id)
    }

    private var transition: AnyTransition {
        reduceMotion
            ? .opacity
            : .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity)
    }

    private func close() {
        withAnimation(AppMotion.fade) { item = nil }
    }
}

extension View {
    /// Shows an `UndoToast` at the bottom while `item` is set, and closes it
    /// after a few seconds or after Undo.
    func undoToast(item: Binding<UndoToastItem?>, bottomPadding: CGFloat = AppTheme.spacing8, onUndo: @escaping (UndoToastItem) -> Void) -> some View {
        modifier(UndoToastPresenter(item: item, bottomPadding: bottomPadding, onUndo: onUndo))
    }
}

// MARK: - LoadingState

/// Loading content with a clear status line.
///
/// Canvas: `LoadingState(label)`. Card surface, 1 pt panel border, radius 18,
/// padding 16, 44 pt minimum height, a 20 pt ring indicator (3 pt panel ring
/// with a blue arc). Announced once, without repeated interruption.
struct LoadingState: View {
    let label: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isSpinning = false

    var body: some View {
        HStack(spacing: AppTheme.spacing12) {
            ZStack {
                Circle().stroke(PipColor.borderPanel, lineWidth: 3)
                Circle()
                    .trim(from: 0, to: 0.25)
                    .stroke(PipColor.accentPrimary, style: StrokeStyle(lineWidth: 3, lineCap: .butt))
                    .rotationEffect(.degrees(isSpinning ? 270 : -90))
            }
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)

            Text(label)
                .font(AppFonts.body)
                .foregroundStyle(PipColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppTheme.spacingMedium)
        .frame(minHeight: 44)
        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                .strokeBorder(PipColor.borderPanel, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("loading_state")
        .onAppear {
            AccessibilityNotification.Announcement(label).post()
            guard !reduceMotion else { return }
            withAnimation(AppMotion.loadingSpin) {
                isSpinning = true
            }
        }
        .onChange(of: reduceMotion) { _, reduce in
            if reduce {
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) { isSpinning = false }
            }
        }
    }
}

// MARK: - EmptyState

/// Empty content with a clear next action.
///
/// Canvas: `EmptyState(title, message, action)`. Card surface, 1 pt strong
/// border, radius 28, padding 24; 22 pt title, secondary message, and a 44 pt
/// blue action with radius 18 and 15 pt bold text.
struct EmptyState: View {
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
            Text(title)
                .font(AppFonts.size(AppFonts.size22, weight: .bold, relativeTo: .title2))
                .foregroundStyle(PipColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, AppTheme.spacing8)

            Text(message)
                .font(AppFonts.body)
                .foregroundStyle(PipColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(AppFonts.size(AppFonts.size15, weight: .bold, relativeTo: .subheadline))
                        .foregroundStyle(PipColor.textOnAccent)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, AppTheme.spacingMedium)
                        .frame(minHeight: 44)
                        .background(PipColor.accentPrimary, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .padding(.top, AppTheme.spacingMedium)
                .accessibilityIdentifier("empty_state_action")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppTheme.spacingLarge)
        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge, style: .continuous)
                .strokeBorder(PipColor.borderStrong, lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("empty_state")
    }
}

// MARK: - ErrorState

/// An error with an explanation and a retry action.
///
/// Canvas: `ErrorState(title, message)`. Card surface, 1 pt control border,
/// radius 18, padding 20; 17 pt title, 15 pt secondary message, and a
/// secondary "Try again" action. VoiceOver announces it once.
struct ErrorState: View {
    let title: String
    let message: String
    var retryTitle = "Try again"
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
            Text(title)
                .font(AppFonts.size(AppFonts.size17, weight: .bold, relativeTo: .headline))
                .foregroundStyle(PipColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            Text(message)
                .font(AppFonts.size(AppFonts.size15, relativeTo: .subheadline))
                .foregroundStyle(PipColor.textSecondary)
                .lineSpacing(15 * 0.4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, AppTheme.spacing8)
                .padding(.bottom, AppTheme.spacingMedium)

            AppActionButton(role: .secondary, action: retry) {
                Text(retryTitle)
            }
            .accessibilityIdentifier("error_state_retry")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppTheme.spacing20)
        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                .strokeBorder(PipColor.borderControl, lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("error_state")
        .onAppear {
            AccessibilityNotification.Announcement("\(title). \(message)").post()
        }
    }
}

struct ValidationMessage: View {
    var title: String?
    let message: String

    @ViewBuilder
    var body: some View {
        if let title {
            VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                Text(title).font(AppFonts.canvasHeadline)
                Text(message).font(AppFonts.body)
            }
            .foregroundStyle(PipColor.textDanger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppTheme.spacing12)
            .background(PipColor.surfaceCard)
            .overlay(alignment: .leading) {
                Rectangle().fill(PipColor.accentDanger).frame(width: AppTheme.stroke3)
            }
            .accessibilityElement(children: .combine)
        } else {
            Text(message)
                .font(PipFont.font(.body, weight: AppFonts.semiboldWeight))
                .foregroundStyle(PipColor.textDanger)
        }
    }
}

#if DEBUG
#Preview("Undo toast") {
    UndoToast(message: "Round removed") {}
}

#Preview("Loading state") {
    LoadingState(label: "Loading games…")
}

#Preview("Empty state") {
    EmptyState(title: "No games yet", message: "Start a game to see it here.", actionTitle: "Start a game") {}
}

#Preview("Error state") {
    ErrorState(title: "Could not load games", message: "Check the connection and try again.") {}
}

#Preview("Validation message") {
    ValidationMessage(title: "Check the score", message: "Enter a valid number to continue.")
}
#endif
