export type Lang = "tr" | "en";

/** Turkish unless the first language the browser asks for is another one. */
export function langOf(acceptLanguage: string | null): Lang {
  const first = (acceptLanguage ?? "").split(",")[0].trim().toLowerCase();
  return first === "" || first === "*" || first.startsWith("tr") ? "tr" : "en";
}
