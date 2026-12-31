import { sha256Hex, signMediaUrl } from "./crypto";
import { getDb } from "./db";
import { choiceLabel, dateLabel, roleLabel, roomLabel, severityLabel, stepLabel, text } from "./labels";
import type { Lang } from "./lang";

export const DEMO_MANIFEST = "e8a4f2c90b7d14a51f7c8a2e4390d11c8b6f3d0a9e2b4c7f1a8d5e0c3b6a9f12";

export type ReportState = "open" | "locked" | "disputed";
export type LinkProblem = "expired" | "changed" | "failed";

interface Damage {
  text: string;
  isKnown: boolean;
  circle: { x: number; y: number; radius: number } | null;
}
interface MediaView {
  id: string;
  isVideo: boolean;
  step: string;
  fingerprint: string;
  url: string | null;
  damages: Damage[];
}
export interface ReportView {
  label: string;
  address: string;
  kind: string;
  version: number;
  date: string;
  manifest: string;
  state: ReportState;
  sentBy: string | null;
  storedRooms: string[];
  rooms: Array<{ id: string; name: string; media: MediaView[]; photoCount: number; damages: Damage[] }>;
  meters: Array<{ id: string; label: string; value: string; subscriber: string | null }>;
  details: Array<{ label: string; value: string }>;
  people: Array<{ id: string; role: string; name: string }>;
  approvals: Array<{ who: string; isApproved: boolean; note: string | null; email: string; ip: string; date: string }>;
}

interface StoredDetails {
  apartmentType?: string;
  furnished?: boolean;
  paintCondition?: string;
  paintNote?: string;
  keys?: { doorKeys?: number; lockChanged?: boolean; buildingTags?: number; garageRemotes?: number; mailboxKeys?: number; siteCards?: number };
  deposit?: { amount?: string; currency?: string; paymentMethod?: string; refundNote?: string };
  duesCleared?: boolean;
  duesNote?: string;
  systems?: { combiStatus?: string; dampnessStatus?: string; windowsStatus?: string; plumbingStatus?: string };
  handover?: { keysReturnedAt?: string; receivedBy?: string; tbk335Statement?: string };
}

const WORDS = {
  tr: {
    home: "Ev", furnished: "eşyalı", empty: "eşyasız", paint: "Boya", keys: "Anahtar ve kartlar",
    door: "daire anahtarı", tag: "bina kartı", remote: "garaj kumandası", mailbox: "posta kutusu anahtarı", site: "site kartı", lock: "kilit değişti",
    deposit: "Depozito", refund: "İade notu", dues: "Aidat", cleared: "Borç yok", owed: "Borçsuz olduğu işaretlenmedi",
    boiler: "Kombi", damp: "Nem ve küf", windows: "Pencereler", plumbing: "Su tesisatı",
    returned: "Anahtar teslim tarihi", received: "Teslim alan", statement: "Tahliye açıklaması", notRead: "Girilmedi",
  },
  en: {
    home: "Home", furnished: "furnished", empty: "unfurnished", paint: "Paint", keys: "Keys and cards",
    door: "flat keys", tag: "building tags", remote: "garage remotes", mailbox: "mailbox keys", site: "estate cards", lock: "lock was changed",
    deposit: "Deposit", refund: "Refund note", dues: "Building dues", cleared: "Nothing owed", owed: "Not marked as paid up",
    boiler: "Boiler", damp: "Damp and mould", windows: "Windows", plumbing: "Plumbing",
    returned: "Key return date", received: "Received by", statement: "Move-out statement", notRead: "Not entered",
  },
} as const;

function detailRows(lang: Lang, d: StoredDetails): ReportView["details"] {
  const w = WORDS[lang];
  const keys = [
    [d.keys?.doorKeys, w.door],
    [d.keys?.buildingTags, w.tag],
    [d.keys?.garageRemotes, w.remote],
    [d.keys?.mailboxKeys, w.mailbox],
    [d.keys?.siteCards, w.site],
  ].filter(([count]) => Number(count) > 0).map(([count, name]) => `${count} ${name}`);
  if (d.keys?.lockChanged) keys.push(w.lock);
  const rows: Array<[string, Array<string | undefined>]> = [
    [w.home, [d.apartmentType && choiceLabel(lang, d.apartmentType), d.apartmentType && (d.furnished ? w.furnished : w.empty)]],
    [w.paint, [d.paintCondition && choiceLabel(lang, d.paintCondition), d.paintNote]],
    [w.keys, keys],
    [w.deposit, d.deposit?.amount
      ? [`${d.deposit.amount} ${choiceLabel(lang, d.deposit.currency ?? "TL")}`, d.deposit.paymentMethod && choiceLabel(lang, d.deposit.paymentMethod)]
      : []],
    [w.refund, [d.deposit?.refundNote]],
    [w.dues, d.duesCleared === undefined ? [d.duesNote] : [d.duesCleared ? w.cleared : w.owed, d.duesNote]],
    [w.boiler, [d.systems?.combiStatus && choiceLabel(lang, d.systems.combiStatus)]],
    [w.damp, [d.systems?.dampnessStatus]],
    [w.windows, [d.systems?.windowsStatus]],
    [w.plumbing, [d.systems?.plumbingStatus]],
    [w.returned, [d.handover?.keysReturnedAt]],
    [w.received, [d.handover?.receivedBy]],
    [w.statement, [d.handover?.tbk335Statement]],
  ];
  return rows
    .map(([label, values]) => ({ label, value: values.filter((v) => v?.trim()).join(", ") }))
    .filter((row) => row.value !== "");
}

const METERS: Record<string, { key: "meter_electric" | "meter_water" | "meter_gas"; unit: string }> = {
  electric: { key: "meter_electric", unit: "kWh" },
  water: { key: "meter_water", unit: "m³" },
  gas: { key: "meter_gas", unit: "m³" },
};

export function demoReport(lang: Lang): ReportView {
  const tr = lang === "tr";
  const room = (id: string, stored: string, photoCount: number, notes: string[] = []) => ({
    id,
    name: roomLabel(lang, stored),
    media: [],
    photoCount,
    damages: notes.map((note) => ({ text: note, isKnown: false, circle: null })),
  });
  return {
    label: tr ? "Kadıköy daire" : "Kadıköy flat",
    address: "Caferağa Mah. Moda Cad. No: 14, Kadıköy, İstanbul",
    kind: text(lang, "report_kind_move_in"),
    version: 1,
    date: dateLabel(lang, "2026-12-01T09:00:00Z"),
    manifest: DEMO_MANIFEST,
    state: "open",
    sentBy: null,
    storedRooms: ["Salon", "Mutfak", "Banyo", "Yatak 1", "Yatak 2", "Balkon", "Antre", "WC", "Sayaçlar"],
    rooms: [
      room("salon", "Salon", 14, tr ? ["Pencere yanı parkede yüzeysel çizik", "Klima alt duvarında boya lekesi"] : ["Light scratch on the floor by the window", "Paint stain on the wall under the air conditioner"]),
      room("mutfak", "Mutfak", 11, [tr ? "Tezgâhın sol köşesinde ince çizik" : "Fine scratch on the left corner of the worktop"]),
      room("yatak1", "Yatak 1", 6),
      room("yatak2", "Yatak 2", 5),
    ],
    meters: [
      { id: "e", label: text(lang, "meter_electric"), value: "14.820 kWh", subscriber: null },
      { id: "w", label: text(lang, "meter_water"), value: "218 m³", subscriber: null },
      { id: "g", label: text(lang, "meter_gas"), value: "1.402 m³", subscriber: null },
    ],
    details: detailRows(lang, {
      apartmentType: "2+1",
      furnished: false,
      paintCondition: "Yeni boyalı",
      keys: { doorKeys: 3, buildingTags: 2, garageRemotes: 1, mailboxKeys: 1 },
      deposit: { amount: "40.000", currency: "TL", paymentMethod: "IBAN / Havale" },
      duesCleared: true,
      systems: { combiStatus: "Çalışıyor" },
    }),
    people: [
      { id: "t", role: roleLabel(lang, "tenant"), name: "Ayşe Yılmaz" },
      { id: "l", role: roleLabel(lang, "landlord"), name: "Mehmet Özdemir" },
    ],
    approvals: [],
  };
}

export function loadReport(token: string, lang: Lang): { report: ReportView } | { problem: LinkProblem } {
  try {
    return readReport(token, lang);
  } catch (error) {
    console.error("[onay] report could not be read:", error instanceof Error ? error.message : "unknown error");
    return { problem: "failed" };
  }
}

function readReport(token: string, lang: Lang): { report: ReportView } | { problem: LinkProblem } {
  const db = getDb();
  const row = db
    .prepare(
      `SELECT i.expires_at, i.used_at, i.sender_email, i.content_sha256 AS sent_content,
              r.id, r.kind, r.version, r.status, r.manifest_sha256, r.content_sha256, r.tr_details_json, r.created_at,
              p.label, p.address_text, p.city, p.floor_unit
       FROM report_invites i
       JOIN reports r ON r.id = i.report_id
       JOIN properties p ON p.id = r.property_id
       WHERE i.token_hash = ?`
    )
    .get(sha256Hex(token)) as Record<string, string | null> | undefined;
  if (!row?.id || !row.expires_at || new Date(row.expires_at).getTime() < Date.now()) return { problem: "expired" };
  if (row.sent_content !== row.content_sha256) return { problem: "changed" };
  const reportId = row.id;

  let details: StoredDetails = {};
  try {
    details = JSON.parse(row.tr_details_json || "{}") as StoredDetails;
  } catch {
    // An unreadable detail block hides only that block.
  }

  const damagesOf = db.prepare("SELECT shape_json, note, severity, existed_at_move_in FROM damages WHERE media_id = ?");
  const mediaOf = db.prepare("SELECT id, kind, step_key, sha256 FROM media WHERE room_id = ? ORDER BY captured_at_device ASC");
  const storedRooms = db.prepare("SELECT id, name FROM rooms WHERE report_id = ? ORDER BY sort ASC").all(reportId) as Array<{ id: string; name: string }>;
  const rooms = storedRooms.map((room) => {
    const media = (mediaOf.all(room.id) as Array<{ id: string; kind: string; step_key: string; sha256: string }>).map((m) => ({
      id: m.id,
      isVideo: m.kind === "video",
      step: stepLabel(lang, m.step_key),
      fingerprint: m.sha256.slice(0, 10),
      url: signMediaUrl(m.id, 900),
      damages: (damagesOf.all(m.id) as Array<{ shape_json: string; note: string | null; severity: string; existed_at_move_in: number }>).map((d) => ({
        text: d.note?.trim() || severityLabel(lang, d.severity),
        isKnown: Boolean(d.existed_at_move_in),
        circle: circleOf(d.shape_json),
      })),
    }));
    return {
      id: room.id,
      name: roomLabel(lang, room.name),
      media,
      photoCount: media.length,
      damages: media.flatMap((m) => m.damages),
    };
  });

  const meters = (
    db.prepare("SELECT id, kind, value, subscriber_no FROM meters WHERE report_id = ?").all(reportId) as Array<{
      id: string;
      kind: string;
      value: string | null;
      subscriber_no: string | null;
    }>
  )
    .filter((m) => m.value?.trim() || m.subscriber_no?.trim())
    .map((m) => ({
      id: m.id,
      label: METERS[m.kind] ? text(lang, METERS[m.kind].key) : m.kind,
      value: m.value?.trim() ? `${m.value} ${METERS[m.kind]?.unit ?? ""}`.trim() : WORDS[lang].notRead,
      subscriber: m.subscriber_no?.trim() || null,
    }));

  const people = (db.prepare("SELECT id, name, role FROM parties WHERE report_id = ?").all(reportId) as Array<{ id: string; name: string; role: string }>).map(
    (p) => ({ id: p.id, name: p.name, role: roleLabel(lang, p.role) })
  );
  const approvals = (
    db
      .prepare("SELECT party_id, decision, note, verified_email, ip_prefix, decided_at FROM approvals WHERE report_id = ? ORDER BY decided_at ASC")
      .all(reportId) as Array<{ party_id: string | null; decision: string; note: string | null; verified_email: string; ip_prefix: string; decided_at: string }>
  ).map((a) => ({
    who: people.find((p) => p.id === a.party_id)?.name || a.verified_email,
    isApproved: a.decision === "approved",
    note: a.note,
    email: a.verified_email,
    ip: a.ip_prefix,
    date: dateLabel(lang, a.decided_at, true),
  }));

  return {
    report: {
      label: row.label ?? "",
      address: [row.address_text, row.floor_unit, row.city].filter((part) => part?.trim()).join(", "),
      kind: text(lang, row.kind === "move_out" ? "report_kind_move_out" : "report_kind_move_in"),
      version: Number(row.version),
      date: dateLabel(lang, row.created_at ?? ""),
      manifest: row.manifest_sha256 ?? "",
      state: row.status === "locked" ? "locked" : row.used_at ? "disputed" : "open",
      sentBy: row.sender_email,
      storedRooms: storedRooms.map((room) => room.name),
      rooms,
      meters,
      details: detailRows(lang, details),
      people,
      approvals,
    },
  };
}

function circleOf(json: string): Damage["circle"] {
  try {
    const shape = JSON.parse(json) as { centerX?: unknown; centerY?: unknown; radius?: unknown };
    const part = (value: unknown, fallback: number) => (Number.isFinite(Number(value)) ? Math.min(1, Math.max(0, Number(value))) : fallback);
    return { x: part(shape.centerX, 0.5), y: part(shape.centerY, 0.5), radius: Math.min(0.45, Math.max(0.03, part(shape.radius, 0.14))) };
  } catch {
    return null;
  }
}
