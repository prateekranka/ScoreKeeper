import SwiftUI
import SceneKit

extension Int {
    func quantityText(_ singular: String, plural: String? = nil) -> String {
        "\(self) \(self == 1 ? singular : plural ?? singular + "s")"
    }
}

enum AppButtonRole: Hashable {
    case primary
    case red
    case green
    case ink
    case highlight
    case secondary
    case destructive
}

struct AppSectionHeader: View {
    let title: String
    var subtitle: String?
    var systemImage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing4) {
            if let systemImage {
                Label(title, systemImage: systemImage)
                    .font(AppFonts.headline)
                    .foregroundStyle(PipColor.textPrimary)
            } else {
                Text(title)
                    .font(AppFonts.headline)
                    .foregroundStyle(PipColor.textPrimary)
            }

            if let subtitle {
                Text(subtitle)
                    .font(AppFonts.label)
                    .foregroundStyle(PipColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ReleaseSheetHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    let systemImage: String
    var titleIdentifier: String?
    @ViewBuilder var trailing: Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.spacing12))
            : AnyLayout(HStackLayout(spacing: AppTheme.spacing12))
        layout {
            Image(systemName: systemImage)
                .font(PipFont.font(.headline, weight: .semibold))
                .foregroundStyle(PipColor.textLink)
                .frame(width: 42, height: 42)
                .background(PipColor.accentPrimary.opacity(0.10), in: RoundedRectangle(cornerRadius: AppTheme.cornerRadius14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadius14, style: .continuous)
                        .strokeBorder(PipColor.accentPrimary.opacity(0.12), lineWidth: 1)
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: AppTheme.spacing2) {
                titleText

                Text(subtitle)
                    .font(AppFonts.label)
                    .foregroundStyle(PipColor.textSecondary)
            }

            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: AppTheme.spacingSmall) }
            trailing
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var titleText: some View {
        if let titleIdentifier {
            Text(title)
                .font(AppFonts.headline)
                .foregroundStyle(PipColor.textPrimary)
                .accessibilityIdentifier(titleIdentifier)
        } else {
            Text(title)
                .font(AppFonts.headline)
                .foregroundStyle(PipColor.textPrimary)
        }
    }
}

extension ReleaseSheetHeader where Trailing == EmptyView {
    init(title: String, subtitle: String, systemImage: String, titleIdentifier: String? = nil) {
        self.init(title: title, subtitle: subtitle, systemImage: systemImage, titleIdentifier: titleIdentifier) {
            EmptyView()
        }
    }
}

struct AppActionButton<LabelContent: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let role: AppButtonRole
    let action: () -> Void
    @ViewBuilder var label: LabelContent

    var body: some View {
        Button(action: action) {
            label
                .font(AppFonts.headline)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 56)
                .padding(.horizontal, AppTheme.spacingMedium)
                .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? AppTheme.spacing9 : 0)
                .foregroundStyle(foregroundStyle)
                .background(backgroundStyle, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                        .strokeBorder(strokeStyle, lineWidth: 1)
                }
                .shadow(color: shadowStyle, radius: role.isSecondary ? 4 : 6, y: role.isSecondary ? 4 : 7)
        }
        .buttonStyle(PressableButtonStyle())

    }

    private var foregroundStyle: Color {
        guard isEnabled else { return PipColor.textSecondary }
        return switch role {
        case .primary, .red, .green:
            PipColor.textOnAccent
        case .ink:
            PipColor.textOnInverse
        case .highlight:
            PipColor.textOnHighlight
        case .destructive:
            PipColor.textOnAccent
        case .secondary:
            PipColor.textPrimary
        }
    }

    private var backgroundStyle: AnyShapeStyle {
        guard isEnabled else { return AnyShapeStyle(PipColor.surfaceCard) }
        return switch role {
        case .primary:
            AnyShapeStyle(PipColor.accentPrimary)
        case .red:
            AnyShapeStyle(PipColor.tintRed)
        case .green:
            AnyShapeStyle(PipColor.tintGreen)
        case .ink:
            AnyShapeStyle(PipColor.surfaceInverse)
        case .highlight:
            AnyShapeStyle(PipColor.accentHighlight)
        case .secondary:
            AnyShapeStyle(PipColor.surfaceCard)
        case .destructive:
            AnyShapeStyle(PipColor.accentDanger)
        }
    }

    /// Canvas `AppActionButton`: 1 pt sheen edge; secondary uses the control border.
    private var strokeStyle: Color {
        switch role {
        case .secondary:
            PipColor.borderControl
        default:
            PipColor.effectSheen
        }
    }

    private var shadowStyle: Color {
        guard isEnabled else { return .clear }
        return role.isSecondary ? PipColor.shadowCard.opacity(0.45) : PipColor.shadowCard
    }
}

private extension AppButtonRole {
    var isSecondary: Bool {
        if case .secondary = self { return true }
        return false
    }
}

// MARK: - Glass + Material Modifier

extension View {
    func appGlass(cornerRadius: CGFloat, isInteractive: Bool = false) -> some View {
        modifier(AppGlassModifier(cornerRadius: cornerRadius, isInteractive: isInteractive))
    }

    func staggeredEntrance(visible: Bool, index: Int) -> some View {
        modifier(StaggeredEntranceModifier(visible: visible, index: index))
    }
}

@MainActor
@ViewBuilder
func glassGroup<Content: View>(spacing: CGFloat = 8, @ViewBuilder content: () -> Content) -> some View {
    if #available(iOS 26.0, *) {
        GlassEffectContainer(spacing: spacing) {
            content()
        }
    } else {
        content()
    }
}

struct AppGlassModifier: ViewModifier {
    let cornerRadius: CGFloat
    let isInteractive: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(PipColor.borderStrong, lineWidth: 1)
                }
        } else if #available(iOS 26.0, *) {
            if isInteractive {
                content.glassEffect(.regular.interactive(), in: .rect(cornerRadius: cornerRadius))
            } else {
                content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            }
        } else {
            content
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(PipColor.effectSheen.opacity(0.52), lineWidth: 1)
                }
        }
    }
}

// MARK: - Staggered Entrance

struct StaggeredEntranceModifier: ViewModifier {
    let visible: Bool
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 10)
            .scaleEffect(visible || reduceMotion ? 1 : 0.98)
            .blur(radius: visible || reduceMotion ? 0 : 2.5)
            .animation(
                reduceMotion
                    ? AppMotion.fade
                    : AppMotion.state.delay(min(Double(index) * 0.045, 0.22)),
                value: visible
            )
    }
}

// MARK: - Primary Navigation

/// Root destinations, from the canvas AppTabBar: Home, Games and You.
enum PipCountTab: String, CaseIterable {
    case home
    case games
    case you

    var accessibilityIdentifier: String {
        "tab_\(rawValue)"
    }

    var title: String {
        rawValue
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .games: return "dice.fill"
        case .you: return "person.crop.circle.fill"
        }
    }

}

private struct PipCountUsesIslandKey: EnvironmentKey {
    static let defaultValue = false
}

private struct PipCountRailInsetKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

private struct PipCountIslandClearanceKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

#if DEBUG
struct PipCountDebugFixtures: Sendable {
    let modes: [String]
    let select: @MainActor @Sendable (String) -> Void
}

private struct PipCountDebugFixturesKey: EnvironmentKey {
    static let defaultValue: PipCountDebugFixtures? = nil
}
#endif

extension EnvironmentValues {
    var pipCountUsesIsland: Bool {
        get { self[PipCountUsesIslandKey.self] }
        set { self[PipCountUsesIslandKey.self] = newValue }
    }

    var pipCountRailInset: CGFloat {
        get { self[PipCountRailInsetKey.self] }
        set { self[PipCountRailInsetKey.self] = newValue }
    }

    var pipCountIslandClearance: CGFloat {
        get { self[PipCountIslandClearanceKey.self] }
        set { self[PipCountIslandClearanceKey.self] = newValue }
    }

    #if DEBUG
    var pipCountDebugFixtures: PipCountDebugFixtures? {
        get { self[PipCountDebugFixturesKey.self] }
        set { self[PipCountDebugFixturesKey.self] = newValue }
    }
    #endif

}

struct PipCountIsland<Content: View>: View {
    @Environment(\.pipCountRailInset) private var railInset
    @ViewBuilder var content: Content

    var body: some View {
        glassGroup {
            HStack(spacing: AppTheme.spacingXSmall) {
                content
            }
            .padding(AppTheme.spacingXSmall)
            .appGlass(cornerRadius: AppTheme.cornerRadius100, isInteractive: true)
            .fixedSize()
        }
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation_island")
    }
}

struct PipCountIslandButton: View {
    let title: String
    let systemImage: String
    let identifier: String
    var isSelected = false
    var showTitle = false
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            PipCountIslandLabel(title: title, systemImage: systemImage, isSelected: isSelected && isEnabled, showTitle: showTitle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct PipCountIslandLabel: View {
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 20
    let title: String
    let systemImage: String
    var isSelected = false
    var showTitle = false

    var body: some View {
        VStack(spacing: AppTheme.spacing1) {
            Image(systemName: systemImage)
                .font(AppFonts.systemFont(size: min(iconSize, AppTheme.icon28), weight: .regular))
            if showTitle {
                Text(title).font(PipFont.font(.caption2, weight: .bold))
            }
        }
        .frame(width: 56, height: 56)
        .foregroundStyle(isSelected ? PipColor.textOnAccent : PipColor.textPrimary)
        .background(isSelected ? PipColor.accentPrimary : PipColor.surfaceCard, in: Capsule())
        .accessibilityLabel(title)
    }
}

struct PipCountBackButton: View {
    @Environment(NavigationRouter.self) private var router

    var body: some View {
        PipCountIslandButton(title: "Back", systemImage: "chevron.left", identifier: "island_back_button") {
            router.pop()
        }
    }
}

private struct PipCountIslandOverlay<Actions: View>: ViewModifier {
    @Environment(\.pipCountUsesIsland) private var usesIsland
    @Environment(\.pipCountRailInset) private var railInset
    @State private var islandHeight: CGFloat = 68
    var isPresented: Bool
    var reservesSpace: Bool
    @ViewBuilder var actions: Actions

    func body(content: Content) -> some View {
        let isVisible = usesIsland && isPresented
        content
            .environment(\.pipCountIslandClearance, isVisible ? 8 : 0)
            .padding(.bottom, isVisible && reservesSpace ? islandHeight + 16 : 0)
            .ignoresSafeArea(.container, edges: railInset > 0 ? .trailing : [])
            .overlay(alignment: .bottomTrailing) {
                if isVisible {
                    PipCountIsland { actions }
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { islandHeight = $0 }
                        .padding(.trailing, AppTheme.spacingMedium)
                        .padding(.bottom, AppTheme.spacing8)
                        .ignoresSafeArea(.container, edges: railInset > 0 ? .trailing : [])
                }
            }
            .background {
                if usesIsland { PipColor.surfacePage.ignoresSafeArea() }
            }
    }
}

private struct PipCountRailHeader: ViewModifier {
    @Environment(\.pipCountRailInset) private var railInset

    func body(content: Content) -> some View {
        content
            .padding(.trailing, railInset)
            .frame(minHeight: railInset * 2, alignment: .topLeading)
    }
}

private struct PipCountScrollContent: ViewModifier {
    @Environment(\.pipCountIslandClearance) private var clearance

    func body(content: Content) -> some View {
        content.padding(.bottom, clearance)
    }
}

extension View {
    func pipCountIsland<Actions: View>(isPresented: Bool = true, reservesSpace: Bool = true, @ViewBuilder actions: () -> Actions) -> some View {
        modifier(PipCountIslandOverlay(isPresented: isPresented, reservesSpace: reservesSpace, actions: actions))
    }

    func pipCountRailHeader() -> some View {
        modifier(PipCountRailHeader())
    }

    func pipCountScrollContent() -> some View {
        modifier(PipCountScrollContent())
    }
}

struct PipCountDiceTool: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var count = 1
    @State private var values = [1, 1]
    @State private var rollCount = 0
    @State private var history: [String] = []
    @State private var rolling = false

    var body: some View {
        VStack(spacing: AppTheme.spacingMedium) {
            HStack {
                ForEach(1...2, id: \.self) { number in
                    Button("\(number)") { count = number }
                        .font(AppFonts.headline)
                        .foregroundStyle(count == number ? PipColor.textOnHighlight : PipColor.textPrimary)
                        .frame(minWidth: 44, minHeight: 44)
                        .background(count == number ? PipColor.accentHighlight : PipColor.surfaceCard)
                        .overlay(Rectangle().stroke(PipColor.borderStrong, lineWidth: 1))
                        .accessibilityAddTraits(count == number ? .isSelected : [])
                        .disabled(rolling)
                }
            }
            HStack(spacing: AppTheme.spacing20) {
                ForEach(0..<count, id: \.self) { index in
                    Button(action: roll) {
                        PipCountDie(value: values[index], rollCount: rollCount, delay: Double(index) * 0.112)
                    }
                    .buttonStyle(.plain)
                    .disabled(rolling)
                    .accessibilityLabel("die \(index + 1): \(values[index]). roll dice")
                }
            }
            .frame(minHeight: 150)
            Text("total \(values.prefix(count).reduce(0, +))")
                .font(AppFonts.title)
                .accessibilityIdentifier("dice_total")
            AppActionButton(role: .highlight, action: roll) {
                Text("roll")
            }
            .disabled(rolling)
            VStack(alignment: .leading, spacing: AppTheme.spacing8) {
                Text("last rolls · newest first").font(AppFonts.label).foregroundStyle(PipColor.textSecondary)
                if history.isEmpty {
                    Text("no rolls yet").font(AppFonts.label)
                } else {
                    Text(history.joined(separator: "   ·   "))
                        .font(AppFonts.label)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func roll() {
        guard !rolling else { return }
        let next = (0..<count).map { _ in Int.random(in: 1...6) }
        rolling = true
        if reduceMotion {
            withAnimation(AppMotion.fade) {
                values.replaceSubrange(0..<count, with: next)
                rollCount += 1
            }
        } else {
            values.replaceSubrange(0..<count, with: next)
            rollCount += 1
        }
        let result = next.map(String.init).joined(separator: " + ")
        history.insert(count == 2 ? "\(result) = \(next.reduce(0, +))" : result, at: 0)
        history = Array(history.prefix(5))
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 200 : 1760 + (count - 1) * 112))
            rolling = false
        }
    }
}

struct PipCountDie: View {
    let value: Int
    let rollCount: Int
    var delay: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        DieScene(value: value, rollCount: rollCount, delay: delay, reduceMotion: reduceMotion)
            .frame(width: 118, height: 132)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("die: \(value)")
    }
}

private struct DieScene: UIViewRepresentable {
    let value: Int
    let rollCount: Int
    let delay: Double
    let reduceMotion: Bool

    func makeCoordinator() -> DieCoordinator { DieCoordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.antialiasingMode = .multisampling4X
        let scene = SCNScene()
        view.scene = scene
        let box = SCNBox(width: 1.3, height: 1.3, length: 1.3, chamferRadius: 0.16)
        box.materials = (1...6).map { face in
            let material = SCNMaterial()
            material.diffuse.contents = faceImage(face)
            material.roughness.contents = 0.65
            return material
        }
        let die = SCNNode(geometry: box)
        scene.rootNode.addChildNode(die)
        context.coordinator.die = die
        die.eulerAngles = orientation(value)
        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.usesOrthographicProjection = true
        camera.camera?.orthographicScale = 1.45
        camera.position = SCNVector3(0, 0, 5)
        scene.rootNode.addChildNode(camera)
        let light = SCNNode()
        light.light = SCNLight()
        light.light?.type = .directional
        light.light?.intensity = 900
        light.eulerAngles = SCNVector3(-0.6, -0.5, 0)
        scene.rootNode.addChildNode(light)
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 450
        scene.rootNode.addChildNode(ambient)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard let die = context.coordinator.die, context.coordinator.lastRoll != rollCount else { return }
        context.coordinator.lastRoll = rollCount
        let target = orientation(value)
        let previous = die.presentation.eulerAngles
        die.removeAllAnimations()
        die.eulerAngles = target
        guard !reduceMotion else {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0.25
            fade.toValue = 1
            fade.duration = 0.2
            die.addAnimation(fade, forKey: "fade")
            return
        }
        let rotation = CAKeyframeAnimation(keyPath: "eulerAngles")
        rotation.values = [NSValue(scnVector3: previous), NSValue(scnVector3: SCNVector3(target.x + 12.566, target.y + 12.566, target.z + 6.283))]
        rotation.keyTimes = [0, 1]
        rotation.timingFunctions = [CAMediaTimingFunction(name: .easeOut)]
        rotation.duration = 1.76
        rotation.beginTime = CACurrentMediaTime() + delay
        rotation.fillMode = .backwards
        die.addAnimation(rotation, forKey: "roll")
        let hop = CAKeyframeAnimation(keyPath: "position.y")
        hop.values = [0, 0.34, 0.08, 0.13, 0]
        hop.keyTimes = [0, 0.28, 0.72, 0.85, 1]
        hop.duration = 1.76
        hop.beginTime = CACurrentMediaTime() + delay
        hop.fillMode = .backwards
        die.addAnimation(hop, forKey: "hop")
    }

    private func orientation(_ face: Int) -> SCNVector3 {
        let tilt: Float = 0.18
        switch face {
        case 2: return SCNVector3(tilt, -.pi / 2 - tilt, 0)
        case 3: return SCNVector3(tilt, .pi - tilt, 0)
        case 4: return SCNVector3(tilt, .pi / 2 - tilt, 0)
        case 5: return SCNVector3(.pi / 2 + tilt, -tilt, 0)
        case 6: return SCNVector3(-.pi / 2 + tilt, -tilt, 0)
        default: return SCNVector3(tilt, -tilt, 0)
        }
    }

    private func faceImage(_ face: Int) -> UIImage {
        let spots: [[Int]] = [[4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8]]
        return UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256)).image { context in
            PipDiceArtwork.face.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
            for spot in spots[face - 1] {
                let x = CGFloat(spot % 3) * 65 + 48
                let y = CGFloat(spot / 3) * 65 + 48
                PipDiceArtwork.rim.setFill()
                context.cgContext.fillEllipse(in: CGRect(x: x, y: y + 3, width: 30, height: 30))
                PipDiceArtwork.pip.setFill()
                context.cgContext.fillEllipse(in: CGRect(x: x, y: y, width: 30, height: 30))
            }
        }
    }

    final class DieCoordinator {
        var die: SCNNode?
        var lastRoll = 0
    }
}

@Observable @MainActor
final class GameNightTimer {
    static let shared = GameNightTimer()
    var duration = 60
    var pausedSeconds = 60
    var endDate: Date?

    func remaining(at date: Date) -> Int {
        guard let endDate else { return pausedSeconds }
        return max(0, Int(endDate.timeIntervalSince(date).rounded(.up)))
    }

    func fraction(at date: Date) -> Double {
        let seconds = endDate.map { max(0, $0.timeIntervalSince(date)) } ?? Double(pausedSeconds)
        return max(0, min(1, seconds / Double(duration)))
    }

    func set(_ seconds: Int) {
        duration = seconds
        pausedSeconds = seconds
        endDate = nil
    }

    func toggle() {
        if endDate != nil {
            pausedSeconds = remaining(at: .now)
            endDate = nil
        } else if pausedSeconds > 0 {
            endDate = Date.now.addingTimeInterval(Double(pausedSeconds))
        }
    }

    func formatted(at date: Date) -> String {
        let value = remaining(at: date)
        return String(format: "%d:%02d", value / 60, value % 60)
    }
}

struct PipCountTimerTool: View {
    @State private var timer = GameNightTimer.shared
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: AppTheme.spacingMedium) {
            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                let remaining = timer.remaining(at: context.date)
                let tint = remaining <= 10 ? PipColor.accentUrgent : PipColor.textPrimary
                VStack(spacing: AppTheme.spacing12) {
                    ZStack {
                        Circle().stroke(PipColor.borderHairline, lineWidth: 5)
                        Circle().trim(from: 0, to: timer.fraction(at: context.date))
                            .stroke(tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        HStack(spacing: AppTheme.spacingNone) {
                            ForEach(Array(timer.formatted(at: context.date).enumerated()), id: \.offset) { _, character in
                                Text(String(character)).frame(width: character == ":" ? 20 : 38)
                            }
                        }
                        .font(AppFonts.size(AppFonts.size60, weight: .black, relativeTo: .largeTitle))
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(tint)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(timer.formatted(at: context.date)) remaining")
                    }
                    .frame(width: 240, height: 240)
                    if remaining == 0 {
                        Text("time's up")
                            .font(AppFonts.headline)
                            .foregroundStyle(PipColor.textDanger)
                            .padding(AppTheme.spacing8)
                            .overlay(Rectangle().stroke(PipColor.accentUrgent, lineWidth: 2))
                    }
                }
            }
            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: AppTheme.spacing8)) : AnyLayout(HStackLayout(spacing: AppTheme.spacing8))
            layout {
                ForEach([30, 60, 120], id: \.self) { seconds in
                    Button(seconds == 30 ? "30s" : seconds == 60 ? "1m" : "2m") { timer.set(seconds) }
                        .font(AppFonts.headline)
                        .foregroundStyle(PipColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(PipColor.surfaceCard, in: Capsule())
                        .overlay(Capsule().stroke(PipColor.borderPanel))
                }
            }
            layout {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let running = timer.endDate != nil && timer.remaining(at: context.date) > 0
                    AppActionButton(role: .red, action: timer.toggle) {
                        Label(running ? "pause" : "start", systemImage: running ? "pause.fill" : "play.fill")
                    }
                    .disabled(timer.remaining(at: context.date) == 0)
                }
                Button("reset") { timer.set(60) }
                    .font(AppFonts.headline)
                    .foregroundStyle(PipColor.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(PipColor.surfaceCard)
                    .overlay(Rectangle().stroke(PipColor.borderPanel))
            }
        }
    }
}

#if DEBUG
#Preview("App action button") {
    AppActionButton(role: .primary, action: {}) { Text("Start game") }.padding(AppTheme.spacingMedium)
}

#Preview("App section header") {
    AppSectionHeader(title: "Game night", subtitle: "Your crew", systemImage: "dice")
}

#Preview("Release sheet header") {
    ReleaseSheetHeader(title: "Roll dice", subtitle: "One or two dice", systemImage: "dice")
}

#Preview("Navigation island") {
    PipCountIsland {
        PipCountIslandButton(title: "Home", systemImage: "house", identifier: "preview_home", isSelected: true) {}
        PipCountBackButton().environment(NavigationRouter())
    }
}

#Preview("Navigation island label") {
    PipCountIslandLabel(title: "Games", systemImage: "dice", showTitle: true)
}

#Preview("Die") {
    PipCountDie(value: 4, rollCount: 0)
}

#Preview("Dice tool") {
    PipCountDiceTool()
}

#Preview("Timer tool") {
    PipCountTimerTool()
}
#endif
