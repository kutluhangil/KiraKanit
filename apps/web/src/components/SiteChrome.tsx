import Link from "next/link";
import { PATHS, SITE, SUPPORT_EMAIL } from "@/content/site";
import type { Lang } from "@/lib/lang";

type Page = "home" | "privacy" | "terms";

export function SiteHeader({ lang, page }: { lang: Lang; page: Page }) {
  const other: Lang = lang === "tr" ? "en" : "tr";
  return (
    <header className="site-header">
      <Link href={PATHS[lang].home} className="wordmark">
        KiraKanıt
      </Link>
      {/* A full page load, because each language has its own document. */}
      <a href={PATHS[other][page]} hrefLang={other} lang={other} className="link">
        {SITE[lang].footer.other}
      </a>
    </header>
  );
}

export function SiteFooter({ lang }: { lang: Lang }) {
  const copy = SITE[lang].footer;
  return (
    <footer className="site-footer">
      <span className="wordmark">KiraKanıt</span>
      <nav aria-label={copy.nav}>
        <Link href={PATHS[lang].privacy}>{copy.privacy}</Link>
        <Link href={PATHS[lang].terms}>{copy.terms}</Link>
        <a href={`mailto:${SUPPORT_EMAIL}`}>{copy.support}</a>
      </nav>
    </footer>
  );
}
