import type { Metadata, Viewport } from "next";
import { PATHS, SITE, SITE_URL } from "@/content/site";
import type { Lang } from "@/lib/lang";
import { COLORS } from "@/lib/tokens";

export const viewport: Viewport = {
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: COLORS.light.bg },
    { media: "(prefers-color-scheme: dark)", color: COLORS.dark.bg },
  ],
};

export function pageMetadata(lang: Lang, page: "home" | "privacy" | "terms", title?: string): Metadata {
  const site = SITE[lang];
  const fullTitle = title ? `${title} | KiraKanıt` : site.metaTitle;
  return {
    metadataBase: new URL(SITE_URL),
    title: fullTitle,
    description: site.metaDescription,
    alternates: {
      canonical: PATHS[lang][page],
      languages: { tr: PATHS.tr[page], en: PATHS.en[page], "x-default": PATHS.tr[page] },
    },
    openGraph: {
      type: "website",
      siteName: "KiraKanıt",
      title: fullTitle,
      description: site.metaDescription,
      url: PATHS[lang][page],
      locale: lang === "tr" ? "tr_TR" : "en_GB",
      images: [{ url: `/paylasim-${lang}.png`, width: 1200, height: 630 }],
    },
    twitter: { card: "summary_large_image" },
  };
}
