import SwiftUI

// MARK: Buttons

struct MaketButtonStyle: ButtonStyle {
    enum Tone { case action, ink, quiet, danger }
    var tone: Tone = .action
    var fillsWidth = true

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var colors: (background: Color, text: Color) {
        switch tone {
        case .action: (KK.action, KK.onAction)
        case .ink: (KK.primary, KK.onPrimary)
        case .quiet: (KK.surfaceSubtle, KK.ink)
        case .danger: (KK.pendingContainer, KK.pendingText)
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(KiraFont.headline)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .foregroundStyle(colors.text)
            .padding(.horizontal, KiraKanitTokens.Spacing.md)
            .padding(.vertical, KiraKanitTokens.Spacing.sm)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: 54)
            .background(colors.background, in: .rect(cornerRadius: KiraKanitTokens.Radius.control))
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.kira(reduceMotion: reduceMotion), value: configuration.isPressed)
            .contentShape(.rect(cornerRadius: KiraKanitTokens.Radius.control))
    }
}

extension ButtonStyle where Self == MaketButtonStyle {
    static func maket(_ tone: MaketButtonStyle.Tone = .action, fillsWidth: Bool = true) -> MaketButtonStyle {
        MaketButtonStyle(tone: tone, fillsWidth: fillsWidth)
    }
}

/// Presses in like a loose model part.
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.kira(reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

struct RoundIconButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(KK.ink)
                .frame(width: 46, height: 46)
                .background(KK.surface, in: .circle)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}

// MARK: Surfaces

extension View {
    func maketCard(padding: CGFloat = 20) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KK.surface, in: .rect(cornerRadius: KiraKanitTokens.Radius.card))
    }

    func maketScreen() -> some View {
        self
            .foregroundStyle(KK.ink)
            .background(KK.bg.ignoresSafeArea())
    }

    /// System forms on the model's table: mint ground, white rows, our type.
    func maketForm() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(KK.bg.ignoresSafeArea())
            .font(KiraFont.body)
            .foregroundStyle(KK.ink)
            .tint(KK.action)
            .scrollDismissesKeyboard(.interactively)
    }
}

struct MaketSection<Content: View>: View {
    let title: String
    var footer: String?
    @ViewBuilder let content: Content

    var body: some View {
        Section {
            content.listRowBackground(KK.surface)
        } header: {
            Text(title)
                .font(KiraFont.headline)
                .foregroundStyle(KK.ink)
                .textCase(nil)
        } footer: {
            if let footer {
                Text(footer)
                    .font(KiraFont.caption)
                    .foregroundStyle(KK.onBgMuted)
            }
        }
    }
}

struct Badge: View {
    enum Tone { case done, pending }
    let text: String
    let tone: Tone

    var body: some View {
        Text(text)
            .font(KiraFont.caption)
            .foregroundStyle(tone == .done ? KK.onPrimaryContainer : KK.pendingText)
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .background(tone == .done ? KK.primaryContainer : KK.pendingContainer, in: .rect(cornerRadius: KiraKanitTokens.Radius.chip))
            .fixedSize()
    }
}

struct ChoiceChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(KiraFont.caption)
                .foregroundStyle(isSelected ? KK.onPrimary : KK.ink)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(isSelected ? KK.primary : KK.surface, in: .rect(cornerRadius: KiraKanitTokens.Radius.chip))
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ScreenHeading: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(KiraFont.display)
                .tracking(-0.8)
                .foregroundStyle(KK.ink)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(KiraFont.text(16, .semibold))
                    .foregroundStyle(KK.onBgMuted)
                    .contentTransition(.numericText())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct EmptyHome: View {
    let title: String
    let message: String
    var actionTitle: String?
    var action: () -> Void = {}

    @State private var turn = HomeModelView.defaultTurn

    var body: some View {
        VStack(spacing: KiraKanitTokens.Spacing.md) {
            HomeModelView(rooms: InspectionReport.defaultRooms(), turn: $turn)
                .frame(height: 280)
            Text(title).font(KiraFont.title)
            Text(message)
                .font(KiraFont.body)
                .foregroundStyle(KK.onBgMuted)
                .multilineTextAlignment(.center)
            if let actionTitle {
                Button(actionTitle, action: action).buttonStyle(.maket())
            }
        }
        .padding(KiraKanitTokens.Spacing.lg)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
    }
}

/// Lets chips wrap onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        let rows = arrange(subviews, width: width)
        return CGSize(width: width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (index, origin) in arrange(subviews, width: bounds.width).origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: ProposedViewSize(subviews[index].sizeThatFits(.unspecified))
            )
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (origins: [CGPoint], height: CGFloat) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (origins, y + rowHeight)
    }
}
