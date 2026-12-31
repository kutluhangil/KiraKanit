import Link from "next/link";
import { headers } from "next/headers";
import { PATHS } from "@/content/site";
import { langOf } from "@/lib/lang";

export default async function NotFound() {
  const lang = langOf((await headers()).get("accept-language"));
  return (
    <main className="sheet">
      <h1>{lang === "tr" ? "Bu sayfa yok" : "This page does not exist"}</h1>
      <p className="lead">
        {lang === "tr" ? "Adres yanlış yazılmış ya da sayfa taşınmış olabilir." : "The address may be mistyped, or the page has moved."}
      </p>
      <Link className="btn btn-primary" href={PATHS[lang].home}>
        {lang === "tr" ? "Ana sayfayı aç" : "Open the home page"}
      </Link>
    </main>
  );
}
