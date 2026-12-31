import { LegalPage } from "@/components/LegalPage";
import { pageMetadata } from "@/components/metadata";
import { PRIVACY } from "@/content/legal";

export const metadata = pageMetadata("en", "privacy", PRIVACY.en.title);

export default function Page() {
  return <LegalPage lang="en" page="privacy" />;
}
