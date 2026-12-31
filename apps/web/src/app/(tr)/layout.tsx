import { Document } from "@/components/Document";

export { viewport } from "@/components/metadata";

export default function Layout({ children }: { children: React.ReactNode }) {
  return <Document lang="tr">{children}</Document>;
}
