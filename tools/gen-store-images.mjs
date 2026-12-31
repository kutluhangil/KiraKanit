#!/usr/bin/env node
// Puts raw app screenshots into the store pictures for the App Store and Google Play.
// Usage: PLAYWRIGHT=/path/to/node_modules/playwright node tools/gen-store-images.mjs <folder with raw captures>
// It also draws the Google Play feature graphic, which needs no captures.
// The folder holds iphone/, ipad/, android/ and tablet/, each with <tr|en>-<screen>.png files.
import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const load = createRequire(path.join(root, "apps/web/package.json"));
const sharp = load("sharp");
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? "playwright");
const raw = path.resolve(process.argv[2] ?? ".");
const out = path.join(root, "docs/store/screenshots");

const INK = "#12312B";
const WHITE = "#FFFFFF";
const SCREENS = {
  "1-report": { color: "#F7DB8C", ink: INK, tr: "Evin ilk hâli elinde kalsın", en: "Keep the home as it was on day one" },
  "7-rooms": { color: "#8EC7E4", ink: INK, tr: "Hangi oda eksik, hemen gör", en: "See which room is missing" },
  "2-capture": { color: "#8EC7E4", ink: INK, tr: "Altı adımda bir oda çek", en: "Capture a room in six steps" },
  "3-damage": { color: "#B9A4E0", ink: INK, tr: "Eski çiziği üstünde işaretle", en: "Circle the old scratch" },
  "4-locked": { color: "#CF3D19", ink: WHITE, tr: "İki onayla çatı kapanır", en: "Two approvals close the roof" },
  "5-compare": { color: "#7DBB86", ink: INK, tr: "Çıkışta neyin değiştiğini gör", en: "See what changed at move-out" },
  "6-pdf": { color: "#F7DB8C", ink: INK, tr: "Hepsi tek PDF'te", en: "All of it in one PDF" },
};
// `type` is the caption size and `width` the device width, both as shares of the picture width.
const SETS = [
  { from: "iphone", to: "app-store/iphone-6.3", w: 1206, h: 2622, type: 0.098, width: 0.84, radius: 0.13 },
  { from: "iphone", to: "app-store/iphone-6.9", w: 1320, h: 2868, type: 0.098, width: 0.84, radius: 0.13 },
  { from: "ipad", to: "app-store/ipad-13", w: 2064, h: 2752, type: 0.072, width: 0.82, radius: 0.035 },
  { from: "android", to: "play/phone", w: 1080, h: 1920, type: 0.09, width: 0.78, radius: 0.07 },
  { from: "tablet", to: "play/tablet", w: 1600, h: 2560, type: 0.075, width: 0.82, radius: 0.035 },
];

const font = fs.readFileSync(path.join(root, "apps/web/src/fonts/red_hat_display_800.woff2")).toString("base64");
const browser = await chromium.launch();
const page = await browser.newPage();

for (const set of SETS) {
  const folder = path.join(raw, set.from);
  if (!fs.existsSync(folder)) continue;
  await page.setViewportSize({ width: set.w, height: set.h });
  for (const file of fs.readdirSync(folder).sort()) {
    const [, lang, screen] = file.match(/^(tr|en)-(.+)\.png$/) ?? [];
    const look = SCREENS[screen];
    if (!look) continue;
    const picture = fs.readFileSync(path.join(folder, file)).toString("base64");
    const px = (share) => `${Math.round(share * set.w)}px`;
    await page.setContent(`<!doctype html><html lang="${lang}"><style>
      @font-face { font-family: Red; src: url(data:font/woff2;base64,${font}); }
      body { margin: 0; height: 100vh; overflow: hidden; background: ${look.color}; color: ${look.ink}; font: 800 ${px(set.type)}/1 Red; letter-spacing: -0.04em; }
      p { box-sizing: border-box; display: flex; align-items: center; height: ${px(set.type * 3.5)}; margin: 0; padding: 0 ${px((1 - set.width) / 2)}; text-wrap: balance; }
      img { display: block; box-sizing: border-box; width: ${px(set.width)}; margin: 0 auto; border: ${px(0.014)} solid ${INK}; border-radius: ${px(set.radius)}; }
    </style><p>${look[lang]}</p><img src="data:image/png;base64,${picture}"></html>`);
    await page.evaluate(() => Promise.all([document.fonts.ready, document.images[0].decode()]));
    const target = path.join(out, set.to, lang, file.slice(3));
    fs.mkdirSync(path.dirname(target), { recursive: true });
    await sharp(await page.screenshot()).removeAlpha().png({ palette: true, quality: 95 }).toFile(target);
    console.log(path.relative(root, target));
  }
}

// Google Play shows this one above the listing.
const icon = fs.readFileSync(path.join(root, "apps/web/src/app/icon.svg"), "utf8").replace(/<rect[^>]*>/, "");
const FEATURE = { tr: "Evin ilk hâli elinde kalsın", en: "Keep the home as it was on day one" };
await page.setViewportSize({ width: 1024, height: 500 });
for (const [lang, text] of Object.entries(FEATURE)) {
  await page.setContent(`<!doctype html><html lang="${lang}"><style>
    @font-face { font-family: Red; src: url(data:font/woff2;base64,${font}); }
    body { display: flex; align-items: center; margin: 0; height: 100vh; overflow: hidden; background: #BFD9D3; color: ${INK}; font: 800 66px/1 Red; letter-spacing: -0.04em; }
    p { flex: 1; margin: 0 0 0 64px; text-wrap: balance; }
    svg { flex: none; width: 520px; height: 520px; margin-right: 10px; }
  </style><p>${text}</p>${icon}</html>`);
  await page.evaluate(() => document.fonts.load("66px Red"));
  await sharp(await page.screenshot()).removeAlpha().png({ palette: true, quality: 95 }).toFile(path.join(root, `docs/store/play/feature-${lang}.png`));
}
await browser.close();
