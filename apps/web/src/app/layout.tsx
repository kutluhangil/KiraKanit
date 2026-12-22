import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "KiraKanıt · Çift Onaylı Kira Teslim Tutanağı",
  description:
    "Eve girişte ve çıkışta oda oda fotoğraflı, SHA-256 parmak izli, iki taraf onaylı kira teslim tutanağı.",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="tr">
      <body>{children}</body>
    </html>
  );
}
