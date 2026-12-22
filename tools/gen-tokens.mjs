#!/usr/bin/env node
/**
 * Reads shared/tokens/tokens.json and generates:
 *  - apps/ios/DesignSystem/Tokens.swift
 *  - apps/android/core/designsystem/src/main/java/dev/kutluhangil/kirakanit/core/designsystem/Tokens.kt
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const tokens = JSON.parse(fs.readFileSync(path.join(rootDir, 'shared/tokens/tokens.json'), 'utf8'));

function hexToSwiftUIColor(hex) {
  const clean = hex.replace('#', '');
  const r = parseInt(clean.slice(0, 2), 16) / 255;
  const g = parseInt(clean.slice(2, 4), 16) / 255;
  const b = parseInt(clean.slice(4, 6), 16) / 255;
  return `Color(red: ${r.toFixed(4)}, green: ${g.toFixed(4)}, blue: ${b.toFixed(4)})`;
}

function hexToKotlinColor(hex) {
  return `Color(0xFF${hex.replace('#', '').toUpperCase()})`;
}

const colorKeys = Object.keys(tokens.color.light);
const swiftColorProps = colorKeys
  .map((k) => {
    const light = hexToSwiftUIColor(tokens.color.light[k]);
    const dark = hexToSwiftUIColor(tokens.color.dark[k]);
    return `        public static func ${k}(for scheme: ColorScheme) -> Color {
            scheme == .dark ? ${dark} : ${light}
        }`;
  })
  .join('\n');

const swiftSpacing = Object.entries(tokens.spacing)
  .map(([k, v]) => `        public static let ${k}: CGFloat = ${v}`)
  .join('\n');

const swiftRadius = Object.entries(tokens.radius)
  .map(([k, v]) => `        public static let ${k}: CGFloat = ${v}`)
  .join('\n');

const swiftContent = `// GENERATED FILE — DO NOT EDIT.
// Source: shared/tokens/tokens.json
// Regenerate: node tools/gen-tokens.mjs

import SwiftUI

public enum KiraKanitTokens {
    public enum Colors {
${swiftColorProps}
    }

    public enum Spacing {
${swiftSpacing}
    }

    public enum Radius {
${swiftRadius}
    }

    public enum Typography {
        public static let displayFamily = "${tokens.typography.displayFamily}"
        public static let bodyFamily = "${tokens.typography.bodyFamily}"
        public static let heroTitleSize: CGFloat = ${tokens.typography.heroTitleSize}
        public static let pageTitleSize: CGFloat = ${tokens.typography.pageTitleSize}
        public static let sectionTitleSize: CGFloat = ${tokens.typography.sectionTitleSize}
        public static let cardTitleSize: CGFloat = ${tokens.typography.cardTitleSize}
        public static let bodySize: CGFloat = ${tokens.typography.bodySize}
        public static let captionSize: CGFloat = ${tokens.typography.captionSize}
        public static let chipSize: CGFloat = ${tokens.typography.chipSize}
    }

    public enum Motion {
        public static let springResponse: Double = ${tokens.motion.springResponse}
        public static let springDamping: Double = ${tokens.motion.springDamping}
        public static let listStaggerSeconds: Double = ${(tokens.motion.listStaggerMs / 1000).toFixed(3)}
        public static let reducedMotionFadeSeconds: Double = ${(tokens.motion.reducedMotionFadeMs / 1000).toFixed(3)}
        public static let maxTransitionSeconds: Double = ${(tokens.motion.maxTransitionMs / 1000).toFixed(3)}
        public static let pressScale: CGFloat = ${tokens.motion.pressScale}

        public static var defaultSpring: Animation {
            .spring(response: springResponse, dampingFraction: springDamping)
        }
    }
}
`;

const swiftOut = path.join(rootDir, 'apps/ios/DesignSystem/Tokens.swift');
fs.mkdirSync(path.dirname(swiftOut), { recursive: true });
fs.writeFileSync(swiftOut, swiftContent, 'utf8');

const ktLightColors = colorKeys
  .map((k) => `    val ${k} = ${hexToKotlinColor(tokens.color.light[k])}`)
  .join('\n');

const ktDarkColors = colorKeys
  .map((k) => `    val ${k} = ${hexToKotlinColor(tokens.color.dark[k])}`)
  .join('\n');

const ktSpacing = Object.entries(tokens.spacing)
  .map(([k, v]) => `    val ${k} = ${v}.dp`)
  .join('\n');

const ktRadius = Object.entries(tokens.radius)
  .map(([k, v]) => `    val ${k} = ${v}.dp`)
  .join('\n');

const ktContent = `// GENERATED FILE — DO NOT EDIT.
// Source: shared/tokens/tokens.json
// Regenerate: node tools/gen-tokens.mjs

package dev.kutluhangil.kirakanit.core.designsystem

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

object KiraKanitLightColors {
${ktLightColors}
}

object KiraKanitDarkColors {
${ktDarkColors}
}

object KiraKanitSpacing {
${ktSpacing}
}

object KiraKanitRadius {
${ktRadius}
}

object KiraKanitTypeSizes {
    val heroTitle = ${tokens.typography.heroTitleSize}.sp
    val heroMetric = ${tokens.typography.heroMetricAndroid}.sp
    val pageTitle = ${tokens.typography.pageTitleSizeAndroid}.sp
    val sectionTitle = ${tokens.typography.sectionTitleSize}.sp
    val cardTitle = ${tokens.typography.cardTitleSize}.sp
    val body = ${tokens.typography.bodySize}.sp
    val caption = ${tokens.typography.captionSize}.sp
    val chip = ${tokens.typography.chipSize}.sp
}

object KiraKanitMotion {
    const val LIST_STAGGER_MS = ${tokens.motion.listStaggerMs}
    const val REDUCED_MOTION_FADE_MS = ${tokens.motion.reducedMotionFadeMs}
    const val MAX_TRANSITION_MS = ${tokens.motion.maxTransitionMs}
    const val PRESS_SCALE = ${tokens.motion.pressScale}f
}
`;

const ktOut = path.join(
  rootDir,
  'apps/android/core/designsystem/src/main/java/dev/kutluhangil/kirakanit/core/designsystem/Tokens.kt'
);
fs.mkdirSync(path.dirname(ktOut), { recursive: true });
fs.writeFileSync(ktOut, ktContent, 'utf8');

console.log(`Generated ${swiftOut}`);
console.log(`Generated ${ktOut}`);
