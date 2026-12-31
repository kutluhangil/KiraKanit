import { Landing } from "@/components/Landing";
import { pageMetadata } from "@/components/metadata";

export const metadata = pageMetadata("tr", "home");

export default function Page() {
  return <Landing lang="tr" />;
}
