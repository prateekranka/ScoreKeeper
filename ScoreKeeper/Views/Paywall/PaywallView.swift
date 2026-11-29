import SwiftUI

struct PaywallView: View {
    let route: PaywallRoute
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.pipCountRailInset) private var railInset
    @State private var selectedPlan: ProProduct?

    private var availablePlans: [ProProduct] {
        (route == .gift ? [.gift] : [.yearly, .lifetime]).filter { storeManager.products[$0] != nil }
    }

    private var plan: ProProduct? {
        if let selectedPlan, availablePlans.contains(selectedPlan) { return selectedPlan }
        return availablePlans.first
    }

    var body: some View {
        Group {
            if route == .main {
                mainPaywall
            } else {
                existingPaywall
            }
        }
        .appBackground()
        .tint(PipColor.surfaceSelected)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(route == .main ? "paywall_main" : "paywall_gift")
        .interactiveDismissDisabled()
        .task(id: route) { await storeManager.loadProducts() }
    }

    private var trialEnded: Bool {
        storeManager.entitlement.subscriptions.contains { $0.isFreeTrial && !$0.isActive(at: Date()) }
    }

    private var mainPaywall: some View {
        GeometryReader { geometry in
            let landscape = geometry.size.width > geometry.size.height && !dynamicTypeSize.isAccessibilitySize
            VStack(spacing: AppTheme.spacing4) {
                paywallHeader
                ScrollView {
                    Group {
                        if landscape {
                            HStack(alignment: .top, spacing: AppTheme.spacing20) {
                                paywallBenefits
                                    .frame(maxWidth: .infinity, alignment: .topLeading)
                                purchaseColumn
                                    .frame(maxWidth: .infinity, alignment: .topLeading)
                            }
                            .padding(AppTheme.spacing12)
                        } else {
                            VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
                                paywallHeading
                                paywallIntro
                                priceField
                                benefitsList
                                accessNote
                                purchaseControls
                            }
                            .padding(AppTheme.spacing20)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: landscape ? max(0, geometry.size.height - 48) : max(0, geometry.size.height - 48), alignment: .topLeading)
                    .background(PipColor.surfaceCard, in: UnevenRoundedRectangle(topLeadingRadius: landscape ? 0 : AppTheme.cornerRadius58))
                }
                .accessibilityIdentifier("paywall_content_scroll")
            }
            .padding(.trailing, railInset)
            .frame(maxWidth: AppTheme.formMaxWidth)
            .frame(maxWidth: .infinity)
            .background(PipColor.surfaceSunken)
        }
    }

    private var paywallHeader: some View {
        HStack {
            Color.clear.frame(width: 44, height: 44)
            Spacer()
            Text(trialEnded ? "trial ended" : "welcome to pipcount")
                .font(PipFont.font(.footnote, weight: .bold))
            Spacer()
            Button { storeManager.closePaywall() } label: {
                Image(systemName: "xmark")
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
            .accessibilityIdentifier("paywall_close_button")
        }
        .foregroundStyle(PipColor.textPrimary)
        .background(PipColor.surfaceCard)
    }

    private var paywallHeading: some View {
        HStack {
            Text(trialEnded ? "trial ended" : "your next game night")
                .font(AppFonts.size(AppFonts.size32, weight: .black, relativeTo: .largeTitle))
                .tracking(-1)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("paywall_title")
            Spacer(minLength: 8)
            Image("OfferDie")
                .resizable().scaledToFit()
                .frame(width: 115, height: 100)
                .accessibilityHidden(true)
        }
        .foregroundStyle(PipColor.textPrimary)
    }

    private var paywallIntro: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing8) {
            Text("every game, every score kept")
                .font(PipFont.font(.callout, weight: .heavy))
            if trialEnded {
                Text("your free trial is over")
                    .font(PipFont.font(.footnote))
            } else if storeManager.trialPeriodText(for: .yearly) != nil {
                Text("start your trial when you are ready")
                    .font(PipFont.font(.footnote))
            }
        }
        .foregroundStyle(PipColor.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var benefitsList: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing5) {
            PaywallBenefit(title: "start as many games as you like", systemImage: "circle.fill")
            PaywallBenefit(title: "keep your history and stats", systemImage: "circle.fill")
            PaywallBenefit(title: "keep every round in the log", systemImage: "circle.fill")
        }
    }

    private var accessNote: some View {
        Text("your history, stats and any game in play stay open when the trial ends")
            .font(PipFont.font(.footnote))
            .foregroundStyle(PipColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var paywallBenefits: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing8) {
            paywallHeading
            paywallIntro
            benefitsList
            accessNote
        }
    }

    private var priceField: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing5) {
            if let plan, let price = priceText(for: plan) {
                if let period = storeManager.trialPeriodText(for: plan) {
                    Text("\(period) free, then \(price)")
                } else {
                    Text(price)
                }
            } else {
                Text("pipcount pro")
            }
            if let plan {
                Text(plan == .lifetime ? "one payment, no subscription" : "renews yearly until cancelled")
                    .font(PipFont.font(.caption, weight: .semibold))
            }
        }
        .font(PipFont.font(.title3, weight: .black))
        .foregroundStyle(PipColor.textOnHighlight)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppTheme.spacing14)
        .background(PipColor.accentHighlight)
    }

    private var purchaseColumn: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing8) {
            priceField
            purchaseControls
        }
    }

    private var purchaseControls: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing8) {
            ForEach(availablePlans, id: \.self) { option in
                planButton(option, title: option == .yearly ? "yearly" : "lifetime", identifier: option == .yearly ? "paywall_plan_yearly" : "paywall_plan_lifetime")
            }
            if case .unavailable(let message) = storeManager.productState {
                Text(message).font(PipFont.font(.subheadline))
            }
            if storeManager.productState == .loaded && availablePlans.isEmpty {
                Text("This offer is unavailable right now").font(PipFont.font(.subheadline))
            }
            if case .failed(let message) = storeManager.purchaseState {
                Text(message).font(PipFont.font(.subheadline))
                    .accessibilityIdentifier("paywall_purchase_status")
            }
            purchaseAction
            VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                if let legalText {
                    Text(legalText)
                        .font(PipFont.font(.footnote))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("paywall_legal_text")
                }
                legalLinks
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("paywall_legal_scroll")
        }
        .foregroundStyle(PipColor.textPrimary)
    }

    private var existingPaywall: some View {
        VStack(spacing: AppTheme.spacingNone) {
            HStack {
                Spacer()
                Button {
                    storeManager.closePaywall()
                } label: {
                    Image(systemName: "xmark")
                        .font(AppFonts.size(AppFonts.size20, weight: .semibold))
                        .foregroundStyle(PipColor.textPrimary)
                        .frame(width: 48, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
                .accessibilityIdentifier("paywall_close_button")
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.trailing, railInset)
            .frame(height: max(48, railInset * 2), alignment: .top)
            .pipCountPageContent(maxWidth: AppTheme.formMaxWidth)

            GeometryReader { proxy in
                ScrollView {
                    VStack(alignment: route == .gift ? .center : .leading, spacing: AppTheme.spacingMedium) {
                        if route == .gift {
                            Image(systemName: "gift")
                                .font(PipFont.font(.largeTitle))
                                .foregroundStyle(PipColor.textPrimary)
                                .accessibilityHidden(true)
                        }
                        Text(route == .gift ? "50% off" : "PipCount Pro")
                            .font(AppFonts.hero)
                            .foregroundStyle(PipColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("paywall_title")

                        if route == .main {
                            VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
                                PaywallBenefit(title: "Unlimited games", systemImage: "infinity")
                                PaywallBenefit(title: "All three formats", systemImage: "square.grid.2x2")
                                PaywallBenefit(title: "Stats & history", systemImage: "chart.bar")
                            }
                            ForEach(availablePlans, id: \.self) { option in
                                planButton(option, title: option == .yearly ? "Yearly" : "Lifetime", identifier: option == .yearly ? "paywall_plan_yearly" : "paywall_plan_lifetime")
                            }
                        } else if let plan, let price = priceText(for: plan) {
                            Text("PipCount Pro · \(price)")
                                .font(AppFonts.title)
                                .foregroundStyle(PipColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if case .unavailable(let message) = storeManager.productState {
                            Text(message)
                                .font(PipFont.font(.subheadline))
                                .foregroundStyle(PipColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if storeManager.productState == .loaded && availablePlans.isEmpty {
                            Text("This offer is unavailable right now")
                                .font(PipFont.font(.subheadline))
                                .foregroundStyle(PipColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if case .failed(let message) = storeManager.purchaseState {
                            Text(message)
                                .font(PipFont.font(.subheadline))
                                .foregroundStyle(PipColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("paywall_purchase_status")
                        }

                        purchaseAction

                        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                            if let legalText {
                                Text(legalText)
                                    .font(PipFont.font(.subheadline))
                                    .foregroundStyle(PipColor.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .accessibilityIdentifier("paywall_legal_text")
                            }
                            legalLinks
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("paywall_legal_scroll")
                    }
                    .padding(AppTheme.spacingMedium)
                    .frame(minHeight: route == .gift ? proxy.size.height : 0)
                    .pipCountPageContent(maxWidth: AppTheme.formMaxWidth)
                }
                .accessibilityIdentifier("paywall_content_scroll")
            }
        }
    }

    @ViewBuilder
    private var purchaseAction: some View {
        if let plan {
            AppActionButton(role: .primary) {
                Task { await storeManager.purchase(plan) }
            } label: {
                HStack { Text(storeManager.isBusy ? "please wait" : primaryTitle(for: plan)); Spacer(); Image(systemName: "arrow.right") }
            }
            .disabled(!storeManager.canPurchase(plan))
            .accessibilityIdentifier("paywall_primary_button")
        } else {
            AppActionButton(role: .primary) {
                Task { await storeManager.loadProducts(forceRetry: true) }
            } label: {
                Text(storeManager.productState == .loading ? "Please wait" : "Retry")
            }
            .disabled(storeManager.productState == .loading)
            .accessibilityIdentifier("paywall_retry_button")
        }
    }

    private func planButton(_ option: ProProduct, title: String, identifier: String) -> some View {
        PlanOption(
            label: "\(title) · \(priceText(for: option) ?? "")",
            trialPeriod: storeManager.trialPeriodText(for: option),
            isSelected: plan == option,
            identifier: identifier,
            action: { selectedPlan = option }
        )
    }

    private func priceText(for plan: ProProduct) -> String? {
        guard let product = storeManager.products[plan] else { return nil }
        return plan == .lifetime ? product.displayPrice : "\(product.displayPrice)/year"
    }

    private var legalText: String? {
        guard let plan, let product = storeManager.products[plan] else { return nil }
        if plan == .lifetime { return "\(product.displayPrice) gives you lifetime access" }
        if let period = storeManager.trialPeriodText(for: plan) {
            return "Your subscription is free for \(period) and then renews at \(product.displayPrice) per year until you cancel"
        }
        return "Your subscription renews at \(product.displayPrice) per year unless you cancel in your Apple Account settings"
    }

    private func primaryTitle(for plan: ProProduct) -> String {
        if plan == .lifetime { return "unlock pipcount" }
        return storeManager.trialPeriodText(for: plan) == nil ? "subscribe" : "start your free trial"
    }

    private var legalLinks: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: AppTheme.spacingMedium) { linkControls }
            VStack(alignment: .leading, spacing: AppTheme.spacingSmall) { linkControls }
        }
        .font(PipFont.font(.subheadline, weight: .semibold))
        .foregroundStyle(PipColor.textPrimary)
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var linkControls: some View {
        Button("restore purchases") { Task { await storeManager.restore() } }
            .disabled(storeManager.isBusy)
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityIdentifier("paywall_restore_button")
        Link("terms", destination: LegalSupportLinks.terms)
            .frame(minWidth: 44, minHeight: 44)
        Link("privacy", destination: LegalSupportLinks.privacyPolicy)
            .frame(minWidth: 44, minHeight: 44)
    }
}
