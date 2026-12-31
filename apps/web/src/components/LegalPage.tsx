import { PRIVACY, TERMS } from "@/content/legal";
import type { Lang } from "@/lib/lang";
import { SiteFooter, SiteHeader } from "./SiteChrome";

export function LegalPage({ lang, page }: { lang: Lang; page: "privacy" | "terms" }) {
  const document = (page === "privacy" ? PRIVACY : TERMS)[lang];
  return (
    <>
      <SiteHeader lang={lang} page={page} />
      <main className="legal">
        <h1>{document.title}</h1>
        <p className="muted">{document.updated}</p>
        <p className="lead">{document.intro}</p>
        {document.sections.map((section) => (
          <section key={section.title}>
            <h2>{section.title}</h2>
            {section.body.map((paragraph) => (
              <p key={paragraph.slice(0, 32)}>{paragraph}</p>
            ))}
          </section>
        ))}
      </main>
      <SiteFooter lang={lang} />
    </>
  );
}
