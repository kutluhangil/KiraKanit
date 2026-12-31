import type { Lang } from "./lang";
import { STRINGS } from "./strings";

type Key = keyof (typeof STRINGS)["tr"];

export function text(lang: Lang, key: Key, ...args: Array<string | number>): string {
  return STRINGS[lang][key].replace(/\{(\d)\}/g, (_, n) => String(args[Number(n)] ?? ""));
}

const ROOMS: Record<string, Key> = {
  "Salon": "room_living",
  "Salon / Yaşam": "room_living_studio",
  "Mutfak": "room_kitchen",
  "Banyo": "room_bath",
  "Üst Banyo": "room_bath_upper",
  "Balkon": "room_balcony",
  "Teras / Balkon": "room_terrace",
  "Antre": "room_hall",
  "WC": "room_wc",
  "Sayaçlar": "room_meters",
};

/** Rooms, choices and steps are stored in Turkish; people read them in their own language. */
export function roomLabel(lang: Lang, stored: string): string {
  const bedroom = /^Yatak (\d+)$/.exec(stored);
  if (bedroom) return text(lang, "room_bed", bedroom[1]);
  return ROOMS[stored] ? text(lang, ROOMS[stored]) : stored;
}

const CHOICES: Record<string, Key> = {
  "Yeni boyalı": "paint_fresh",
  "Temiz (hafif izli)": "paint_clean",
  "Boyasız teslim": "paint_none",
  "Kiracı boyayacak": "paint_tenant",
  "Dubleks": "home_duplex",
  "Gram Altın": "currency_gold",
  "IBAN / Havale": "pay_transfer",
  "Vadeli Hesap (TBK 342)": "pay_deposit",
  "Elden": "pay_cash",
  "Çalışıyor": "system_works",
  "Sorunlu / Bakım Gerekli": "system_faulty",
  "Yok": "system_absent",
};
export const choiceLabel = (lang: Lang, stored: string) => (CHOICES[stored] ? text(lang, CHOICES[stored]) : stored);

const STEPS: Record<string, Key> = {
  wide: "step_wide",
  walls: "step_walls",
  floor: "step_floor",
  ceiling: "step_ceiling",
  doors_windows: "step_doors",
  appliances: "step_appliances",
};
export const stepLabel = (lang: Lang, key: string) => (STEPS[key] ? text(lang, STEPS[key]) : key);

const SEVERITIES: Record<string, Key> = {
  scratch: "severity_scratch",
  broken: "severity_broken",
  stain: "severity_stain",
  missing: "severity_missing",
  not_working: "severity_not_working",
};
export const severityLabel = (lang: Lang, key: string) => (SEVERITIES[key] ? text(lang, SEVERITIES[key]) : key);

export function roleLabel(lang: Lang, role: string): string {
  return text(lang, role === "landlord" ? "role_landlord" : role === "agent" ? "role_agent" : "role_tenant");
}

export function dateLabel(lang: Lang, iso: string, withTime = false): string {
  return new Intl.DateTimeFormat(lang === "tr" ? "tr-TR" : "en-GB", {
    dateStyle: "long",
    timeStyle: withTime ? "short" : undefined,
    timeZone: "Europe/Istanbul",
  }).format(new Date(iso));
}
