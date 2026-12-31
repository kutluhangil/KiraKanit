import { headers } from "next/headers";
import { langOf, type Lang } from "@/lib/lang";

export type Search = Promise<Record<string, string | string[] | undefined>>;

/** `?lang=` wins over the language of the browser. */
export async function pageLang(search: Search): Promise<Lang> {
  const { lang } = await search;
  if (lang === "tr" || lang === "en") return lang;
  return langOf((await headers()).get("accept-language"));
}
