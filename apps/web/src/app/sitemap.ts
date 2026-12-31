import type { MetadataRoute } from "next";
import { PATHS, SITE_URL } from "@/content/site";

export default function sitemap(): MetadataRoute.Sitemap {
  return (["home", "privacy", "terms"] as const).flatMap((page) =>
    (["tr", "en"] as const).map((lang) => ({
      url: SITE_URL + PATHS[lang][page],
      alternates: { languages: { tr: SITE_URL + PATHS.tr[page], en: SITE_URL + PATHS.en[page] } },
    }))
  );
}
