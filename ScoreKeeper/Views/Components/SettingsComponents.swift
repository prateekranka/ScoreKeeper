import SwiftUI

struct AppSettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            Text(title)
                .columnHeaderStyle()
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: AppTheme.spacingNone) {
                content
            }
            .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                    .strokeBorder(PipColor.borderPanel, lineWidth: 1)
            }
        }
    }
}

struct SettingsRow: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    let detail: String?
    let systemImage: String
    let identifier: String
    var showsSeparator = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppTheme.spacing12) {
                Image(systemName: systemImage)
                    .font(AppFonts.systemFont(size: AppFonts.size20, weight: .regular))
                    .frame(width: 28)
                    .foregroundStyle(isEnabled ? PipColor.textPrimary : PipColor.textOnDisabled)
                    .accessibilityHidden(true)
                Text(title)
                    .font(AppFonts.body)
                    .foregroundStyle(isEnabled ? PipColor.textPrimary : PipColor.textOnDisabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let detail {
                    Text(detail)
                        .font(AppFonts.body)
                        .foregroundStyle(isEnabled ? PipColor.textSecondary : PipColor.textOnDisabled)
                        .monospacedDigit()
                }
                Image(systemName: "chevron.right")
                    .font(AppFonts.systemFont(size: AppFonts.size14, weight: .semibold))
                    .foregroundStyle(isEnabled ? PipColor.textSecondary : PipColor.textOnDisabled)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .frame(minHeight: 56)
            .background(isEnabled ? Color.clear : PipColor.surfaceDisabled)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .overlay(alignment: .bottom) {
            if showsSeparator {
                Rectangle().fill(PipColor.borderHairline).frame(height: 1).padding(.leading, AppTheme.spacing56)
            }
        }
    }
}

struct LegalSupportLink: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            Image(systemName: systemImage)
                .font(PipFont.font(.title3))
                .foregroundStyle(PipColor.textLink)
                .frame(width: 34)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: AppTheme.spacing2) {
                Text(title)
                    .font(AppFonts.headline)
                    .foregroundStyle(PipColor.textPrimary)

            }

            Spacer(minLength: AppTheme.spacingSmall)

            Image(systemName: "arrow.up.right")
                .font(PipFont.font(.body, weight: .semibold))
                .foregroundStyle(PipColor.textSecondary)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct PaywallBenefit: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppTheme.spacingSmall) {
            Image(systemName: systemImage)
            Text(title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(AppFonts.body)
        .foregroundStyle(PipColor.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct PlanOption: View {
    let label: LocalizedStringKey
    let trialPeriod: String?
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                Label(label, systemImage: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(AppFonts.headline)
                if let trialPeriod {
                    Text("\(trialPeriod) free")
                        .font(PipFont.font(.subheadline, weight: AppFonts.semiboldWeight))
                }
            }
            .foregroundStyle(PipColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: AppTheme.spacing52, alignment: .leading)
            .padding(AppTheme.spacingMedium)
            .background(PipColor.surfaceCard)
            .overlay {
                Rectangle()
                    .strokeBorder(isSelected ? PipColor.borderBold : PipColor.borderStrong, lineWidth: isSelected ? AppTheme.stroke2 : AppTheme.stroke1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

#if DEBUG
#Preview("Settings section") {
    AppSettingsSection(title: "Settings") {
        SettingsRow(title: "Appearance", detail: "System", systemImage: "circle.lefthalf.filled", identifier: "preview_appearance", showsSeparator: false) {}
    }
    .padding(AppTheme.spacingMedium)
}

#Preview("Settings row") {
    SettingsRow(title: "Appearance", detail: "System", systemImage: "circle.lefthalf.filled", identifier: "preview_appearance") {}
}

#Preview("Legal support link") {
    LegalSupportLink(title: "privacy policy", systemImage: "hand.raised")
}
#Preview("Plan option") {
    PlanOption(label: "yearly · $12/year", trialPeriod: "7 days", isSelected: true, identifier: "preview_plan") {}
}

#Preview("Paywall benefit") {
    PaywallBenefit(title: "Stats & history", systemImage: "chart.bar")
}
#endif
