// GENERATED FILE — DO NOT EDIT.
// Source: shared/tokens/tokens.json
// Regenerate: node tools/gen-tokens.mjs

import SwiftUI

/// Colors that follow the light and dark appearance.
public enum KK {
    public static let bg = dynamic(light: 0xBFD9D3, dark: 0x0F2420)
    public static let surface = dynamic(light: 0xFFFFFF, dark: 0x1A3831)
    public static let surfaceSubtle = dynamic(light: 0xEDF4F2, dark: 0x24483F)
    public static let ink = dynamic(light: 0x12312B, dark: 0xEAF4F0)
    public static let muted = dynamic(light: 0x3B5A53, dark: 0xA9C6BE)
    public static let onBgMuted = dynamic(light: 0x2C5149, dark: 0xA9C6BE)
    public static let primary = dynamic(light: 0x12312B, dark: 0xEAF4F0)
    public static let onPrimary = dynamic(light: 0xFFFFFF, dark: 0x0F2420)
    public static let primaryContainer = dynamic(light: 0xD5EBE4, dark: 0x2C5A4F)
    public static let onPrimaryContainer = dynamic(light: 0x12312B, dark: 0xEAF4F0)
    public static let action = dynamic(light: 0xCF3D19, dark: 0xFF8460)
    public static let onAction = dynamic(light: 0xFFFFFF, dark: 0x2A0E05)
    public static let pendingText = dynamic(light: 0x9E2C0F, dark: 0xFFB39C)
    public static let pendingContainer = dynamic(light: 0xFBE0D8, dark: 0x4A2318)
    public static let pendingDot = dynamic(light: 0xCF3D19, dark: 0xFF8460)
    public static let divider = dynamic(light: 0xDDE8E5, dark: 0x2C5148)
    public static let outline = dynamic(light: 0xA5C6BF, dark: 0x41685E)
    public static let modelBase = dynamic(light: 0xA5C6BF, dark: 0x0A1A17)
    public static let modelSlab = dynamic(light: 0xF4F8F6, dark: 0x294A42)
    public static let modelWall = dynamic(light: 0xFFFFFF, dark: 0xF1F7F5)
    public static let modelWallSide = dynamic(light: 0xDDE8E5, dark: 0xC3D6D0)
    public static let modelEmpty = dynamic(light: 0xFFFFFF, dark: 0x2F5148)
    public static let modelEmptyStripe = dynamic(light: 0xF7D9CF, dark: 0x5B3428)
    public static let roof = dynamic(light: 0xE4572E, dark: 0xE4572E)
    public static let roofShade = dynamic(light: 0xB93E1B, dark: 0xB93E1B)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        func ui(_ hex: UInt32) -> UIColor {
            UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        }
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? ui(dark) : ui(light) })
    }
}

public enum KiraKanitTokens {
    public enum Model {
        public static let salon = Color(red: 0.9137, green: 0.6431, blue: 0.3569)
        public static let mutfak = Color(red: 0.9647, green: 0.8627, blue: 0.5490)
        public static let banyo = Color(red: 0.5490, green: 0.7804, blue: 0.8902)
        public static let yatak = Color(red: 0.7255, green: 0.6431, blue: 0.8784)
        public static let yatak2 = Color(red: 0.9490, green: 0.6392, blue: 0.6275)
        public static let balkon = Color(red: 0.4902, green: 0.7333, blue: 0.5176)
        public static let antre = Color(red: 0.9098, green: 0.8863, blue: 0.8235)
        public static let wc = Color(red: 0.6549, green: 0.8353, blue: 0.9098)
        public static let sayac = Color(red: 0.8353, green: 0.8235, blue: 0.7843)
        public static let diger = Color(red: 0.8510, green: 0.7647, blue: 0.6471)
        public static let blue = Color(red: 0.1843, green: 0.4353, blue: 0.5608)
        public static let cream = Color(red: 0.9843, green: 0.9529, blue: 0.8863)
        public static let wood = Color(red: 0.5490, green: 0.3529, blue: 0.2118)
        public static let white = Color(red: 1.0000, green: 1.0000, blue: 1.0000)
        public static let terracotta = Color(red: 0.7882, green: 0.4431, blue: 0.2392)
        public static let purple = Color(red: 0.4941, green: 0.3804, blue: 0.7216)
        public static let purpleDark = Color(red: 0.4196, green: 0.3098, blue: 0.6588)
        public static let coral = Color(red: 0.7882, green: 0.3686, blue: 0.3451)
        public static let coralDark = Color(red: 0.7216, green: 0.2706, blue: 0.2471)
        public static let ink = Color(red: 0.0706, green: 0.1922, blue: 0.1686)
        public static let crack = Color(red: 0.8510, green: 0.2627, blue: 0.1176)
        public static let scratch = Color(red: 0.3569, green: 0.2039, blue: 0.0784)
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
        public static let chip: CGFloat = 12
        public static let control: CGFloat = 17
        public static let bar: CGFloat = 22
        public static let card: CGFloat = 26
        public static let full: CGFloat = 999
    }

    public enum Typography {
        public static let display: CGFloat = 32
        public static let title: CGFloat = 24
        public static let section: CGFloat = 20
        public static let headline: CGFloat = 17
        public static let body: CGFloat = 16
        public static let callout: CGFloat = 15
        public static let caption: CGFloat = 14
        public static let micro: CGFloat = 12.5
    }

    public enum Motion {
        public static let springResponse: Double = 0.35
        public static let springDamping: Double = 0.85
        public static let listStaggerSeconds: Double = 0.030
        public static let reducedMotionFadeSeconds: Double = 0.150
        public static let maxTransitionSeconds: Double = 0.450
        public static let modelRiseSeconds: Double = 0.85
        public static let modelStaggerSeconds: Double = 0.09
        public static let modelLiftSeconds: Double = 0.45
        public static let roofSeconds: Double = 1.1
        public static let pressScale: CGFloat = 0.97

        public static var defaultSpring: Animation {
            .spring(response: springResponse, dampingFraction: springDamping)
        }
    }
}
