import localFont from "next/font/local";
import type { Lang } from "@/lib/lang";
import "@/styles/tokens.css";
import "@/styles/site.css";

const display = localFont({
  src: [
    { path: "../fonts/red_hat_display_500.woff2", weight: "500" },
    { path: "../fonts/red_hat_display_600.woff2", weight: "600" },
    { path: "../fonts/red_hat_display_700.woff2", weight: "700" },
    { path: "../fonts/red_hat_display_800.woff2", weight: "800" },
  ],
  display: "swap",
});

/** The shared `<html>`. Each language group has its own root layout, so `lang` is always right. */
export function Document({ lang, children }: { lang: Lang; children: React.ReactNode }) {
  return (
    // The film script may add a class before React starts.
    <html lang={lang} className={display.className} suppressHydrationWarning>
      <body>{children}</body>
    </html>
  );
}
