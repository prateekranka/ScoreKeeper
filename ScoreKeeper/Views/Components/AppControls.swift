import SwiftUI

struct AppToggle<Label: View>: View {
    @Binding var isOn: Bool
    @ViewBuilder var label: Label

    var body: some View {
        Toggle(isOn: $isOn) { label }
            .toggleStyle(.switch)
            .tint(PipColor.accentPrimary)
    }
}

extension AppToggle where Label == Text {
    init(_ title: LocalizedStringKey, isOn: Binding<Bool>) {
        self.init(isOn: isOn) { Text(title) }
    }
}

struct AppSegmentedControl<Selection: Hashable, Options: View>: View {
    let title: LocalizedStringKey
    @Binding var selection: Selection
    @ViewBuilder var options: Options

    var body: some View {
        Picker(title, selection: $selection) { options }
            .pickerStyle(.segmented)
            .tint(PipColor.surfaceSelected)
    }
}

struct AppPicker<Selection: Hashable, Options: View>: View {
    let title: String
    @Binding var selection: Selection
    @ViewBuilder var options: Options

    var body: some View {
        Picker(title, selection: $selection) { options }
            .pickerStyle(.menu)
            .font(PipFont.font(.body, weight: AppFonts.semiboldWeight))
            .tint(PipColor.surfaceSelected)
            .frame(maxWidth: .infinity, minHeight: AppTheme.spacing52, alignment: .leading)
            .padding(.horizontal, AppTheme.spacingSmall)
            .background(PipColor.surfaceSunken, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(PipColor.borderHairline, lineWidth: AppTheme.stroke1)
            }
    }
}

enum AppTextFieldStyle {
    case standard
    case playerName
    case targetScore(hasError: Bool)
}

struct AppTextField<Field: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: LocalizedStringKey
    @Binding var text: String
    let style: AppTextFieldStyle
    let configure: (TextField<Text>) -> Field

    init(
        _ title: LocalizedStringKey,
        text: Binding<String>,
        style: AppTextFieldStyle = .standard,
        @ViewBuilder configure: @escaping (TextField<Text>) -> Field
    ) {
        self.title = title
        _text = text
        self.style = style
        self.configure = configure
    }

    @ViewBuilder
    var body: some View {
        let input = configure(TextField(title, text: $text)).textFieldStyle(.plain)
        switch style {
        case .playerName:
            input
                .font(AppFonts.headline)
                .foregroundStyle(PipColor.textPrimary)
                .padding(.horizontal, AppTheme.spacingSmall)
                .padding(.vertical, AppTheme.spacing12)
                .background(PipColor.surfaceCard)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(PipColor.borderHairline).frame(height: AppTheme.stroke1)
                }
        case .targetScore(let hasError):
            input
                .font(AppFonts.body)
                .padding(.horizontal, AppTheme.spacingMedium)
                .frame(minHeight: AppTheme.spacing56)
                .background(PipColor.surfaceSunken, in: fieldShape)
                .overlay { fieldShape.strokeBorder(hasError ? PipColor.accentDanger : PipColor.borderHairline, lineWidth: AppTheme.stroke1) }
        case .standard:
            input
                .font(AppFonts.body)
                .foregroundStyle(isEnabled ? PipColor.textPrimary : PipColor.textOnDisabled)
                .padding(.horizontal, AppTheme.spacing12)
                .frame(minHeight: AppTheme.touchMinimum)
                .background(isEnabled ? PipColor.surfaceCard : PipColor.surfaceDisabled, in: fieldShape)
                .overlay { fieldShape.strokeBorder(PipColor.borderControl, lineWidth: AppTheme.stroke1) }
        }
    }

    private var fieldShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
    }
}

extension AppTextField where Field == TextField<Text> {
    init(_ title: LocalizedStringKey, text: Binding<String>, style: AppTextFieldStyle = .standard) {
        self.init(title, text: text, style: style) { $0 }
    }
}

struct AppSlider: View {
    let title: LocalizedStringKey
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...1
    var step: Double = 0.05

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing4) {
            Text(title)
                .font(AppFonts.canvasHeadline)
                .foregroundStyle(PipColor.textPrimary)
                .accessibilityHidden(true)
            Slider(value: $value, in: range, step: step) { Text(title) }
                .tint(PipColor.accentPrimary)
                .frame(minHeight: AppTheme.touchMinimum)
        }
    }
}

struct AppTabBar<Selection: Hashable, Content: TabContent>: View where Content.TabValue == Selection {
    @Binding var selection: Selection
    @TabContentBuilder<Selection> var content: Content

    var body: some View {
        TabView(selection: $selection) { content }
            .tabViewStyle(.sidebarAdaptable)
            .tint(PipColor.surfaceSelected)
    }
}

#Preview("App toggle") {
    @Previewable @State var isOn = true
    AppToggle("no repeat rounds", isOn: $isOn)
        .padding(AppTheme.spacingMedium)
}

#Preview("App segmented control") {
    @Previewable @State var rule = 1
    AppSegmentedControl(title: "win condition", selection: $rule) {
        Text("highest score wins").tag(1)
        Text("lowest score wins").tag(2)
    }
    .padding(AppTheme.spacingMedium)
}

#Preview("App text field") {
    @Previewable @State var name = ""
    AppTextField("player name", text: $name)
        .padding(AppTheme.spacingMedium)
}

#Preview("App slider") {
    @Previewable @State var value = 0.5
    AppSlider(title: "Volume", value: $value)
        .padding(AppTheme.spacingMedium)
}

#if DEBUG
#Preview("App picker") {
    AppPicker(title: "Player", selection: .constant(1)) { Text("Maya").tag(1) }
}

#Preview("App tab bar") {
    AppTabBar(selection: .constant(1)) {
        Tab("Home", systemImage: "house", value: 1) { Text("Home") }
        Tab("Games", systemImage: "dice", value: 2) { Text("Games") }
    }
}
#endif
