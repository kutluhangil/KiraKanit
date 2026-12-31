import { createHash } from "node:crypto";
import Image from "next/image";
import Link from "next/link";
import { SITE } from "@/content/site";
import { FILM_GATE } from "@/lib/filmGate";
import type { Lang } from "@/lib/lang";
import { Essay } from "./Essay";
import { Fingerprint } from "./Fingerprint";
import { Opening } from "./Opening";
import { SiteFooter, SiteHeader } from "./SiteChrome";

export function Landing({ lang }: { lang: Lang }) {
  const copy = SITE[lang];
  return (
    <>
      <script dangerouslySetInnerHTML={{ __html: FILM_GATE }} />
      <SiteHeader lang={lang} page="home" />
      <main>
        <Opening copy={copy.opening} />
        <Essay copy={copy.essay} />
        <section className="steps" aria-labelledby="steps-title">
          <h2 id="steps-title">{copy.steps.title}</h2>
          <ol>
            {copy.steps.items.map((step) => (
              <li key={step.image}>
                <Image src={step.image} alt={step.alt} width={603} height={1311} unoptimized />
                <h3>{step.title}</h3>
                <p>{step.body}</p>
              </li>
            ))}
          </ol>
        </section>
        <Fingerprint
          copy={copy.fingerprint}
          originalHash={createHash("sha256").update(copy.fingerprint.original).digest("hex")}
        />
        <section className="facts" aria-labelledby="facts-title">
          <h2 id="facts-title">{copy.facts.title}</h2>
          <dl>
            {copy.facts.items.map((fact) => (
              <div key={fact.title}>
                <dt>{fact.title}</dt>
                <dd>{fact.body}</dd>
              </div>
            ))}
          </dl>
        </section>
        <section className="closing">
          <h2>{copy.closing.title}</h2>
          <p>{copy.closing.body}</p>
          <Link className="btn btn-action" href={copy.opening.demoHref} prefetch={false}>
            {copy.opening.cta}
          </Link>
        </section>
      </main>
      <SiteFooter lang={lang} />
    </>
  );
}
