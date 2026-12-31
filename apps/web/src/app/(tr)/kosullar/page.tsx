import { LegalPage } from "@/components/LegalPage";
import { pageMetadata } from "@/components/metadata";
import { TERMS } from "@/content/legal";

export const metadata = pageMetadata("tr", "terms", TERMS.tr.title);

export default function Page() {
  return <LegalPage lang="tr" page="terms" />;
}
