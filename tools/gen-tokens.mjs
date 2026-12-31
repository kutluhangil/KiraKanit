#!/usr/bin/env node
/**
 * Reads shared/tokens/tokens.json and generates:
 *  - apps/ios/DesignSystem/Tokens.swift
 *  - apps/android/core/designsystem/src/main/java/dev/kutluhangil/kirakanit/core/designsystem/Tokens.kt
 *  - apps/web/src/styles/tokens.css and apps/web/src/lib/tokens.ts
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
  .map((k) => `    public static let ${k} = dynamic(light: 0x${tokens.color.light[k].slice(1)}, dark: 0x${tokens.color.dark[k].slice(1)})`)
  .join('\n');

const swiftSpacing = Object.entries(tokens.spacing)
  .map(([k, v]) => `        public static let ${k}: CGFloat = ${v}`)
  .join('\n');

const swiftRadius = Object.entries(tokens.radius)
  .map(([k, v]) => `        public static let ${k}: CGFloat = ${v}`)
  .join('\n');

const { family, ...typeSizes } = tokens.typography;
const swiftType = Object.entries(typeSizes)
  .map(([k, v], i) => `${i ? '        ' : ''}public static let ${k}: CGFloat = ${v}`)
  .join('\n');
const swiftModel = Object.entries(tokens.model)
  .map(([k, v]) => `        public static let ${k} = ${hexToSwiftUIColor(v)}`)
  .join('\n');

const swiftContent = `// GENERATED FILE — DO NOT EDIT.
// Source: shared/tokens/tokens.json
// Regenerate: node tools/gen-tokens.mjs

import SwiftUI

/// Colors that follow the light and dark appearance.
public enum KK {
${swiftColorProps}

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
${swiftModel}
    }

    public enum Spacing {
${swiftSpacing}
    }

    public enum Radius {
${swiftRadius}
    }

    public enum Typography {
        ${swiftType}
    }

    public enum Motion {
        public static let springResponse: Double = ${tokens.motion.springResponse}
        public static let springDamping: Double = ${tokens.motion.springDamping}
        public static let listStaggerSeconds: Double = ${(tokens.motion.listStaggerMs / 1000).toFixed(3)}
        public static let reducedMotionFadeSeconds: Double = ${(tokens.motion.reducedMotionFadeMs / 1000).toFixed(3)}
        public static let maxTransitionSeconds: Double = ${(tokens.motion.maxTransitionMs / 1000).toFixed(3)}
        public static let modelRiseSeconds: Double = ${tokens.motion.modelRiseMs / 1000}
        public static let modelStaggerSeconds: Double = ${tokens.motion.modelStaggerMs / 1000}
        public static let modelLiftSeconds: Double = ${tokens.motion.modelLiftMs / 1000}
        public static let roofSeconds: Double = ${tokens.motion.roofMs / 1000}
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

const ktColorFields = colorKeys.map((k) => `    val ${k}: Color,`).join('\n');
const ktColors = (mode) =>
  colorKeys.map((k) => `    ${k} = ${hexToKotlinColor(tokens.color[mode][k])},`).join('\n');

const ktSpacing = Object.entries(tokens.spacing)
  .map(([k, v]) => `    val ${k} = ${v}.dp`)
  .join('\n');

const ktRadius = Object.entries(tokens.radius)
  .map(([k, v]) => `    val ${k} = ${v}.dp`)
  .join('\n');

const ktType = Object.entries(typeSizes)
  .map(([k, v]) => `    val ${k} = ${v}.sp`)
  .join('\n');
const ktModel = Object.entries(tokens.model)
  .map(([k, v]) => `    val ${k} = ${hexToKotlinColor(v)}`)
  .join('\n');

const ktContent = `// GENERATED FILE — DO NOT EDIT.
// Source: shared/tokens/tokens.json
// Regenerate: node tools/gen-tokens.mjs

package dev.kutluhangil.kirakanit.core.designsystem

import androidx.compose.runtime.Immutable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Immutable
class KiraKanitColors(
${ktColorFields}
)

val KiraKanitLightColors = KiraKanitColors(
${ktColors('light')}
)

val KiraKanitDarkColors = KiraKanitColors(
${ktColors('dark')}
)

object KiraKanitModelColors {
${ktModel}
}

object KiraKanitSpacing {
${ktSpacing}
}

object KiraKanitRadius {
${ktRadius}
}

object KiraKanitTypeSizes {
${ktType}
}

object KiraKanitMotion {
    const val LIST_STAGGER_MS = ${tokens.motion.listStaggerMs}
    const val REDUCED_MOTION_FADE_MS = ${tokens.motion.reducedMotionFadeMs}
    const val MAX_TRANSITION_MS = ${tokens.motion.maxTransitionMs}
    const val MODEL_RISE_MS = ${tokens.motion.modelRiseMs}
    const val MODEL_STAGGER_MS = ${tokens.motion.modelStaggerMs}
    const val MODEL_LIFT_MS = ${tokens.motion.modelLiftMs}
    const val ROOF_MS = ${tokens.motion.roofMs}
    const val PRESS_SCALE = ${tokens.motion.pressScale}f
}
`;

const ktOut = path.join(
  rootDir,
  'apps/android/core/designsystem/src/main/java/dev/kutluhangil/kirakanit/core/designsystem/Tokens.kt'
);
fs.mkdirSync(path.dirname(ktOut), { recursive: true });
fs.writeFileSync(ktOut, ktContent, 'utf8');

// The window behind the first frame uses the same ground color as the app.
for (const [mode, folder] of [['light', 'values'], ['dark', 'values-night']]) {
  const xmlOut = path.join(rootDir, 'apps/android/app/src/main/res', folder, 'colors.xml');
  fs.mkdirSync(path.dirname(xmlOut), { recursive: true });
  fs.writeFileSync(
    xmlOut,
    `<?xml version="1.0" encoding="utf-8"?>\n<!-- GENERATED FILE, DO NOT EDIT. Regenerate: node tools/gen-tokens.mjs -->\n<resources>\n    <color name="ground">${tokens.color[mode].bg}</color>\n</resources>\n`,
    'utf8'
  );
  console.log(`Generated ${xmlOut}`);
}
const cssVars = (mode) =>
  Object.entries(tokens.color[mode])
    .map(([k, v]) => `  --${k.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`)}: ${v};`)
    .join('\n');
const webNote = 'GENERATED FILE, DO NOT EDIT. Source: shared/tokens/tokens.json. Regenerate: node tools/gen-tokens.mjs';
const webFiles = {
  'apps/web/src/styles/tokens.css': `/* ${webNote} */
:root {
  color-scheme: light dark;
${cssVars('light')}
${Object.entries(tokens.radius).map(([k, v]) => `  --radius-${k}: ${v}px;`).join('\n')}
}

@media (prefers-color-scheme: dark) {
  :root {
${cssVars('dark').replace(/^/gm, '  ')}
  }
}
`,
  'apps/web/src/lib/tokens.ts': `// ${webNote}
export const COLORS = ${JSON.stringify(tokens.color, null, 2)} as const;

export const MODEL = ${JSON.stringify(tokens.model, null, 2)} as const;

export const MOTION = ${JSON.stringify(tokens.motion, null, 2)} as const;
`,
};
for (const [file, content] of Object.entries(webFiles)) {
  const out = path.join(rootDir, file);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, content, 'utf8');
  console.log(`Generated ${out}`);
}
console.log(`Generated ${swiftOut}`);
console.log(`Generated ${ktOut}`);
