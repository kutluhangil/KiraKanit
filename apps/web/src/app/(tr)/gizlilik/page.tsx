import { LegalPage } from "@/components/LegalPage";
import { pageMetadata } from "@/components/metadata";
import { PRIVACY } from "@/content/legal";

export const metadata = pageMetadata("tr", "privacy", PRIVACY.tr.title);

export default function Page() {
  return <LegalPage lang="tr" page="privacy" />;
}
