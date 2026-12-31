import { LegalPage } from "@/components/LegalPage";
import { pageMetadata } from "@/components/metadata";
import { TERMS } from "@/content/legal";

export const metadata = pageMetadata("en", "terms", TERMS.en.title);

export default function Page() {
  return <LegalPage lang="en" page="terms" />;
}
