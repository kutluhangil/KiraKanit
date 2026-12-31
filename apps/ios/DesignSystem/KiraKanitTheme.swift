import SwiftUI

public enum KiraFont {
    /// Red Hat Display at a design size that follows Dynamic Type.
    public static func text(_ size: CGFloat, _ weight: Font.Weight = .medium, relativeTo style: Font.TextStyle = .body) -> Font {
        let name: String
        switch weight {
        case .black, .heavy: name = "RedHatDisplay-ExtraBold"
        case .bold: name = "RedHatDisplay-Bold"
        case .semibold: name = "RedHatDisplay-SemiBold"
        default: name = "RedHatDisplay-Medium"
        }
        return .custom(name, size: size, relativeTo: style)
    }

    public static var display: Font { text(KiraKanitTokens.Typography.display, .heavy, relativeTo: .largeTitle) }
    public static var title: Font { text(KiraKanitTokens.Typography.title, .heavy, relativeTo: .title2) }
    public static var section: Font { text(KiraKanitTokens.Typography.section, .heavy, relativeTo: .title3) }
    public static var headline: Font { text(KiraKanitTokens.Typography.headline, .bold, relativeTo: .headline) }
    public static var body: Font { text(KiraKanitTokens.Typography.body, .medium, relativeTo: .body) }
    public static var callout: Font { text(KiraKanitTokens.Typography.callout, .medium, relativeTo: .callout) }
    public static var caption: Font { text(KiraKanitTokens.Typography.caption, .semibold, relativeTo: .footnote) }
    public static var micro: Font { text(KiraKanitTokens.Typography.micro, .semibold, relativeTo: .caption) }
    public static let hash: Font = .system(.caption2, design: .monospaced)
}

public extension Animation {
    /// The app spring, or a short fade when the person asked for less motion.
    static func kira(reduceMotion: Bool) -> Animation {
        reduceMotion
            ? .easeInOut(duration: KiraKanitTokens.Motion.reducedMotionFadeSeconds)
            : KiraKanitTokens.Motion.defaultSpring
    }
}

private struct KiraGlassModifier<S: Shape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let shape: S

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(KK.surface, in: shape)
                .overlay(shape.stroke(KK.outline, lineWidth: 1))
        } else {
            content.glassEffect(.regular.interactive(), in: shape)
        }
    }
}

public extension View {
    func kiraGlass<S: Shape>(in shape: S) -> some View {
        modifier(KiraGlassModifier(shape: shape))
    }
}
