import type { Metadata } from "next";
import { headers } from "next/headers";
import { Document } from "@/components/Document";
import { langOf } from "@/lib/lang";

export { viewport } from "@/components/metadata";

export const metadata: Metadata = { title: "KiraKanıt", robots: { index: false, follow: false } };

export default async function Layout({ children }: { children: React.ReactNode }) {
  const lang = langOf((await headers()).get("accept-language"));
  return <Document lang={lang}>{children}</Document>;
}
