import SwiftUI

public extension KiraKanitTokens.Colors {
    /// High-contrast foreground on `primary(for: scheme)` across Light (#FFFFFF on deep navy) and Dark (#0B121D on sky blue).
    static func onPrimary(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.0431, green: 0.0706, blue: 0.1137) : .white
    }
}

public enum KiraKanitFont {
    public static func serif(_ size: CGFloat, bold: Bool = false, relativeTo textStyle: Font.TextStyle = .title) -> Font {
        let name = bold ? "SourceSerif4-Bold" : "SourceSerif4-SemiBold"
        return .custom(name, size: size, relativeTo: textStyle)
    }

    public static func body(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        let name: String
        switch weight {
        case .bold, .heavy, .black:
            name = "Inter-Bold"
        case .semibold:
            name = "Inter-SemiBold"
        case .medium:
            name = "Inter-Medium"
        default:
            name = "Inter-Regular"
        }
        return .custom(name, size: size, relativeTo: textStyle)
    }
}

public struct KiraGlassCircleModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    let tint: Color?

    public func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(tint ?? KiraKanitTokens.Colors.surface(for: scheme), in: Circle())
                .overlay(Circle().stroke(KiraKanitTokens.Colors.outline(for: scheme), lineWidth: 1))
        } else if let tint {
            content
                .glassEffect(.regular.tint(tint).interactive(), in: .circle)
        } else {
            content
                .glassEffect(.regular.interactive(), in: .circle)
        }
    }
}

public struct KiraGlassCapsuleModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    let tint: Color?

    public func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(tint ?? KiraKanitTokens.Colors.surface(for: scheme), in: Capsule())
                .overlay(Capsule().stroke(KiraKanitTokens.Colors.outline(for: scheme), lineWidth: 1))
        } else if let tint {
            content
                .glassEffect(.regular.tint(tint).interactive(), in: .capsule)
        } else {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
        }
    }
}

public extension View {
    func kiraGlassCircle(tint: Color? = nil) -> some View {
        modifier(KiraGlassCircleModifier(tint: tint))
    }

    func kiraGlassCapsule(tint: Color? = nil) -> some View {
        modifier(KiraGlassCapsuleModifier(tint: tint))
    }

    func kiraAnimation(_ reduceMotion: Bool) -> Animation {
        reduceMotion
            ? .easeInOut(duration: KiraKanitTokens.Motion.reducedMotionFadeSeconds)
            : KiraKanitTokens.Motion.defaultSpring
    }
}
