// GENERATED FILE — DO NOT EDIT.
// Source: shared/tokens/tokens.json
// Regenerate: node tools/gen-tokens.mjs

import SwiftUI

public enum KiraKanitTokens {
    public enum Colors {
        public static func bg(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.0431, green: 0.0706, blue: 0.1137) : Color(red: 0.9569, green: 0.9647, blue: 0.9765)
        }
        public static func bgAndroid(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.0431, green: 0.0706, blue: 0.1137) : Color(red: 0.9686, green: 0.9765, blue: 0.9882)
        }
        public static func surface(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.0784, green: 0.1255, blue: 0.2000) : Color(red: 1.0000, green: 1.0000, blue: 1.0000)
        }
        public static func surfaceSubtle(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.1098, green: 0.1686, blue: 0.2588) : Color(red: 0.9137, green: 0.9333, blue: 0.9608)
        }
        public static func ink(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.9333, green: 0.9490, blue: 0.9725) : Color(red: 0.0588, green: 0.1059, blue: 0.1765)
        }
        public static func muted(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.6078, green: 0.6588, blue: 0.7373) : Color(red: 0.3333, green: 0.3843, blue: 0.4549)
        }
        public static func primary(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.6157, green: 0.7216, blue: 0.9255) : Color(red: 0.1137, green: 0.2314, blue: 0.4314)
        }
        public static func primaryContainer(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.1176, green: 0.2078, blue: 0.3686) : Color(red: 0.8392, green: 0.8902, blue: 1.0000)
        }
        public static func onPrimaryContainer(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.8627, green: 0.9059, blue: 1.0000) : Color(red: 0.0431, green: 0.1373, blue: 0.3137)
        }
        public static func pendingText(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.9608, green: 0.7098, blue: 0.3843) : Color(red: 0.5412, green: 0.2941, blue: 0.0000)
        }
        public static func pendingDot(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.9608, green: 0.6196, blue: 0.0431) : Color(red: 0.7686, green: 0.4157, blue: 0.0000)
        }
        public static func divider(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.1412, green: 0.2039, blue: 0.3020) : Color(red: 0.8941, green: 0.9098, blue: 0.9333)
        }
        public static func outline(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.2000, green: 0.2784, blue: 0.4000) : Color(red: 0.7608, green: 0.7922, blue: 0.8392)
        }
        public static func ambientBlue(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.0980, green: 0.1686, blue: 0.2902) : Color(red: 0.8392, green: 0.8902, blue: 1.0000)
        }
        public static func ambientViolet(for scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(red: 0.1373, green: 0.1176, blue: 0.2275) : Color(red: 0.9059, green: 0.8863, blue: 0.9608)
        }
    }

    public enum Spacing {
        public static let xxs: CGFloat = 4
        public static let xs: CGFloat = 8
        public static let sm: CGFloat = 12
        public static let md: CGFloat = 16
        public static let lg: CGFloat = 20
        public static let xl: CGFloat = 24
        public static let xxl: CGFloat = 32
    }

    public enum Radius {
        public static let pill: CGFloat = 12
        public static let chip: CGFloat = 18
        public static let card: CGFloat = 24
        public static let hero: CGFloat = 28
        public static let heroAndroid: CGFloat = 32
        public static let full: CGFloat = 999
    }

    public enum Typography {
        public static let displayFamily = "Source Serif 4"
        public static let bodyFamily = "Inter"
        public static let heroTitleSize: CGFloat = 30
        public static let pageTitleSize: CGFloat = 32
        public static let sectionTitleSize: CGFloat = 20
        public static let cardTitleSize: CGFloat = 15
        public static let bodySize: CGFloat = 14
        public static let captionSize: CGFloat = 12.5
        public static let chipSize: CGFloat = 13
    }

    public enum Motion {
        public static let springResponse: Double = 0.35
        public static let springDamping: Double = 0.85
        public static let listStaggerSeconds: Double = 0.030
        public static let reducedMotionFadeSeconds: Double = 0.150
        public static let maxTransitionSeconds: Double = 0.450
        public static let pressScale: CGFloat = 0.97

        public static var defaultSpring: Animation {
            .spring(response: springResponse, dampingFraction: springDamping)
        }
    }
}
