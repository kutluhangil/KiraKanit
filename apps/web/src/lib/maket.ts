import { COLORS, MODEL } from "./tokens";

/**
 * The paper model home, drawn on a 2D canvas with the painter's algorithm.
 * Same numbers as `MaketGeometry.swift` / `MaketRenderer.swift` and their Kotlin twins.
 */
export type Theme = "light" | "dark";
type Palette = Record<keyof typeof COLORS.light, string>;
type Point3 = [number, number, number];
export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}
export type RoomKind = "salon" | "mutfak" | "banyo" | "yatak" | "yatak2" | "balkon" | "antre" | "wc" | "sayac" | "diger";
export interface PlanRoom {
  name: string;
  kind: RoomKind;
  rect: Rect;
}
interface Box extends Rect {
  height: number;
  color: string;
}

export const PLAN = { w: 264, h: 228 };
const WALL_HEIGHT = 24;

const WEIGHT: Record<RoomKind, number> = {
  salon: 5, yatak: 4, yatak2: 4, mutfak: 3, banyo: 2.2, antre: 1.8, balkon: 1.8, diger: 1.8, wc: 1.2, sayac: 1,
};

/** Furniture as fractions of the room: x, y, width, depth, then height in plan units. */
const FURNITURE: Record<RoomKind, Array<[number, number, number, number, number, keyof typeof MODEL]>> = {
  salon: [[0.083, 0.164, 0.217, 0.636, 16, "blue"], [0.5, 0.327, 0.283, 0.309, 9, "cream"], [0.83, 0.109, 0.117, 0.545, 20, "wood"]],
  mutfak: [[0.071, 0.079, 0.857, 0.237, 18, "white"], [0.357, 0.526, 0.357, 0.316, 13, "terracotta"]],
  banyo: [[0.1, 0.079, 0.4, 0.763, 12, "white"], [0.633, 0.605, 0.267, 0.263, 14, "white"]],
  yatak: [[0.106, 0.095, 0.424, 0.155, 18, "purpleDark"], [0.106, 0.262, 0.424, 0.619, 12, "white"], [0.788, 0.119, 0.152, 0.738, 28, "purple"]],
  yatak2: [[0.077, 0.066, 0.558, 0.131, 28, "coral"], [0.385, 0.361, 0.519, 0.42, 12, "white"], [0.385, 0.795, 0.519, 0.115, 18, "coralDark"]],
  balkon: [[0.067, 0.235, 0.133, 0.47, 16, "terracotta"], [0.767, 0.235, 0.15, 0.47, 12, "terracotta"]],
  antre: [[0.75, 0.2, 0.208, 0.4, 20, "wood"]],
  wc: [[0.25, 0.158, 0.45, 0.474, 12, "white"]],
  sayac: [[0.214, 0.095, 0.5, 0.238, 24, "ink"], [0.214, 0.405, 0.5, 0.238, 24, "blue"], [0.214, 0.714, 0.5, 0.19, 24, "terracotta"]],
  diger: [[0.3, 0.3, 0.4, 0.4, 12, "wood"]],
};

function boxesOf(room: Pick<PlanRoom, "kind" | "rect">): Box[] {
  const { rect } = room;
  return FURNITURE[room.kind].map(([x, y, w, d, height, material]) => ({
    x: rect.x + x * rect.w,
    y: rect.y + y * rect.h,
    w: w * rect.w,
    h: d * rect.h,
    height,
    color: MODEL[material],
  }));
}

export function kindOf(name: string, bedroomIndex = 0): RoomKind {
  const n = name.toLocaleLowerCase("tr-TR");
  const has = (...words: string[]) => words.some((word) => n.includes(word));
  if (has("wc", "tuvalet")) return "wc";
  if (has("banyo", "duş")) return "banyo";
  if (has("mutfak")) return "mutfak";
  if (has("yatak", "çocuk", "misafir")) return bedroomIndex % 2 === 0 ? "yatak" : "yatak2";
  if (has("salon", "yaşam", "oturma")) return "salon";
  if (has("balkon", "teras", "bahçe")) return "balkon";
  if (has("antre", "hol", "koridor", "giriş")) return "antre";
  if (has("sayaç")) return "sayac";
  return "diger";
}

/** The 2+1 plan drawn by hand for the design; other homes are packed with `squarify`. */
const TWO_PLUS_ONE: Record<string, Rect> = {
  "Salon": { x: 0, y: 34, w: 120, h: 110 },
  "Mutfak": { x: 120, y: 0, w: 84, h: 76 },
  "Banyo": { x: 204, y: 0, w: 60, h: 76 },
  "Yatak 1": { x: 0, y: 144, w: 132, h: 84 },
  "Yatak 2": { x: 160, y: 106, w: 104, h: 122 },
  "Balkon": { x: 0, y: 0, w: 120, h: 34 },
  "Antre": { x: 120, y: 76, w: 144, h: 30 },
  "WC": { x: 120, y: 106, w: 40, h: 38 },
  "Sayaçlar": { x: 132, y: 144, w: 28, h: 84 },
};
export const SAMPLE_ROOMS = Object.keys(TWO_PLUS_ONE);

export function layout(names: string[]): PlanRoom[] {
  let bedrooms = 0;
  const kinds = names.map((name) => {
    const kind = kindOf(name, bedrooms);
    if (kind === "yatak" || kind === "yatak2") bedrooms += 1;
    return kind;
  });
  const isDrawn = names.length === SAMPLE_ROOMS.length && new Set(names).size === names.length && names.every((n) => TWO_PLUS_ONE[n]);
  const rects = isDrawn
    ? names.map((n) => TWO_PLUS_ONE[n])
    : squarify(kinds.map((k) => WEIGHT[k]), { x: 0, y: 0, ...PLAN });
  return names.map((name, i) => ({ name, kind: kinds[i], rect: rects[i] }));
}

/** Squarified treemap: fills `bounds` completely and keeps every room close to a square. */
function squarify(weights: number[], bounds: Rect): Rect[] {
  const unit = (bounds.w * bounds.h) / weights.reduce((a, b) => a + b, 0);
  const queue = weights.map((_, i) => i).sort((a, b) => weights[b] - weights[a] || a - b);
  const result: Rect[] = [];
  let free = { ...bounds };
  const worst = (row: number[], side: number) => {
    const areas = row.map((i) => weights[i] * unit);
    const sum = areas.reduce((a, b) => a + b, 0);
    return Math.max((side * side * Math.max(...areas)) / (sum * sum), (sum * sum) / (side * side * Math.min(...areas)));
  };
  while (queue.length > 0) {
    const side = Math.min(free.w, free.h);
    const row = [queue.shift()!];
    while (queue.length > 0 && worst([...row, queue[0]], side) <= worst(row, side)) row.push(queue.shift()!);
    const thickness = row.reduce((sum, i) => sum + weights[i] * unit, 0) / side;
    const isWide = free.w >= free.h;
    let offset = 0;
    for (const i of row) {
      const length = (weights[i] * unit) / thickness;
      result[i] = isWide
        ? { x: free.x, y: free.y + offset, w: thickness, h: length }
        : { x: free.x + offset, y: free.y, w: length, h: thickness };
      offset += length;
    }
    free = isWide
      ? { x: free.x + thickness, y: free.y, w: free.w - thickness, h: free.h }
      : { x: free.x, y: free.y + thickness, w: free.w, h: free.h - thickness };
  }
  return result;
}

const rad = (degrees: number) => (degrees * Math.PI) / 180;
export const clamp = (value: number, low = 0, high = 1) => Math.min(high, Math.max(low, value));

/** Ease-out with a small overshoot, the "settling block" feel of the model. */
export function settle(t: number, overshoot = 1.1): number {
  const p = clamp(t) - 1;
  return 1 + (overshoot + 1) * p * p * p + overshoot * p * p;
}

export class Camera {
  constructor(
    readonly tilt: number,
    readonly turn: number,
    readonly scale: number,
    readonly pivot: { x: number; y: number },
    readonly screen: { x: number; y: number }
  ) {}

  project([x, y, z]: Point3): [number, number] {
    const a = rad(this.turn);
    const t = rad(this.tilt);
    const px = (x - this.pivot.x) * this.scale;
    const py = (y - this.pivot.y) * this.scale;
    const pz = z * this.scale;
    const rx = px * Math.cos(a) - py * Math.sin(a);
    const ry = px * Math.sin(a) + py * Math.cos(a);
    // The focal length grows with the model, so a large model is not distorted more than a small one.
    const focal = 1500 * Math.max(1, this.scale);
    const k = focal / (focal - (ry * Math.sin(t) + pz * Math.cos(t)));
    return [this.screen.x + rx * k, this.screen.y + (ry * Math.cos(t) - pz * Math.sin(t)) * k];
  }

  get nearX() {
    return Math.sin(rad(this.turn)) >= 0 ? 1 : -1;
  }
  get nearY() {
    return Math.cos(rad(this.turn)) >= 0 ? 1 : -1;
  }
}

/** Back-to-front order for rectangles that do not overlap on the plan. */
function paintOrder(rects: Rect[], camera: Camera): number[] {
  const side = (aMin: number, aMax: number, bMin: number, bMax: number, near: number) =>
    aMax <= bMin + 0.01 ? -near : aMin >= bMax - 0.01 ? near : 0;
  const isBehind = (a: Rect, b: Rect) => {
    const x = side(a.x, a.x + a.w, b.x, b.x + b.w, camera.nearX);
    const y = side(a.y, a.y + a.h, b.y, b.y + b.h, camera.nearY);
    return (x < 0 && y <= 0) || (y < 0 && x <= 0);
  };
  const depth = (r: Rect) => (r.x + r.w / 2) * camera.nearX + (r.y + r.h / 2) * camera.nearY;
  let rest = rects.map((_, i) => i);
  const order: number[] = [];
  while (rest.length > 0) {
    const free = rest.filter((i) => !rest.some((j) => j !== i && isBehind(rects[j], rects[i])));
    const next = (free.length > 0 ? free : rest).reduce((a, b) => (depth(rects[a]) <= depth(rects[b]) ? a : b));
    order.push(next);
    rest = rest.filter((i) => i !== next);
  }
  return order;
}

class Renderer {
  constructor(
    readonly ctx: CanvasRenderingContext2D,
    readonly camera: Camera,
    readonly kk: Palette
  ) {}

  face(points: Point3[], color: string, shade = 0, opacity = 1) {
    const { ctx } = this;
    ctx.save();
    ctx.globalAlpha *= opacity;
    ctx.beginPath();
    points.forEach((p, i) => ctx[i === 0 ? "moveTo" : "lineTo"](...this.camera.project(p)));
    ctx.closePath();
    ctx.fillStyle = color;
    ctx.fill();
    if (shade > 0) {
      ctx.globalAlpha *= shade;
      ctx.fillStyle = MODEL.ink;
      ctx.fill();
    }
    ctx.restore();
  }

  line(points: Point3[], color: string, width: number) {
    const { ctx } = this;
    ctx.beginPath();
    points.forEach((p, i) => ctx[i === 0 ? "moveTo" : "lineTo"](...this.camera.project(p)));
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.stroke();
  }

  /** Draws the first `amount` (0 to 1) of a polyline. */
  partial(points: Array<[number, number]>, color: string, width: number, amount: number) {
    const lengths = points.slice(1).map((p, i) => Math.hypot(p[0] - points[i][0], p[1] - points[i][1]));
    let left = lengths.reduce((a, b) => a + b, 0) * clamp(amount);
    const { ctx } = this;
    ctx.save();
    ctx.lineCap = ctx.lineJoin = "round";
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.beginPath();
    ctx.moveTo(...points[0]);
    for (let i = 0; i < lengths.length && left > 0; i += 1) {
      const t = Math.min(1, left / lengths[i]);
      ctx.lineTo(points[i][0] + (points[i + 1][0] - points[i][0]) * t, points[i][1] + (points[i + 1][1] - points[i][1]) * t);
      left -= lengths[i];
    }
    ctx.stroke();
    ctx.restore();
  }

  floor(r: Rect, z: number): Point3[] {
    return [[r.x, r.y, z], [r.x + r.w, r.y, z], [r.x + r.w, r.y + r.h, z], [r.x, r.y + r.h, z]];
  }
  wallX(x: number, r: Rect, z0: number, z1: number): Point3[] {
    return [[x, r.y, z0], [x, r.y + r.h, z0], [x, r.y + r.h, z1], [x, r.y, z1]];
  }
  wallY(y: number, r: Rect, z0: number, z1: number): Point3[] {
    return [[r.x, y, z0], [r.x + r.w, y, z0], [r.x + r.w, y, z1], [r.x, y, z1]];
  }

  block(r: Rect, z0: number, z1: number, color: string) {
    this.face(this.wallX(this.camera.nearX > 0 ? r.x + r.w : r.x, r, z0, z1), color, 0.3);
    this.face(this.wallY(this.camera.nearY > 0 ? r.y + r.h : r.y, r, z0, z1), color, 0.16);
    this.face(this.floor(r, z1), color);
  }

  base(w: number, h: number, margin = 14) {
    const grown = (m: number): Rect => ({ x: -m, y: -m, w: w + 2 * m, h: h + 2 * m });
    this.block(grown(margin), -16, -10, this.kk.modelBase);
    this.block(grown(margin - 4), -9, -1, this.kk.modelSlab);
  }

  furniture(boxes: Box[], z: number, rise: number) {
    for (const i of paintOrder(boxes, this.camera)) this.block(boxes[i], z, z + boxes[i].height * rise, boxes[i].color);
  }

  room(room: PlanRoom, rise: number) {
    const r = room.rect;
    if (rise <= 0.02) {
      this.face(this.floor(r, 0), this.kk.modelEmpty);
      const { ctx } = this;
      ctx.save();
      ctx.setLineDash([6, 4]);
      this.line([...this.floor(r, 0), [r.x, r.y, 0]], this.kk.action, 2);
      ctx.restore();
      return;
    }
    const top = WALL_HEIGHT * rise;
    const { nearX, nearY } = this.camera;
    this.face(this.floor(r, 0), MODEL[room.kind]);
    this.face(this.wallY(nearY > 0 ? r.y : r.y + r.h, r, 0, top), this.kk.modelWall);
    this.face(this.wallX(nearX > 0 ? r.x : r.x + r.w, r, 0, top), this.kk.modelWallSide);
    this.furniture(boxesOf(room), 0, rise);
    this.face(this.wallX(nearX > 0 ? r.x + r.w : r.x, r, 0, top), this.kk.modelWallSide, 0, 0.66);
    this.face(this.wallY(nearY > 0 ? r.y + r.h : r.y, r, 0, top), this.kk.modelWall, 0, 0.66);
  }

  roof(closed: number) {
    if (closed <= 0.01) return;
    const { ctx, kk } = this;
    const z = 128 - 103 * closed;
    const eave = 8;
    const ridgeY = PLAN.h / 2;
    const slope = Math.tan(rad(27.8));
    const ridgeZ = z + (ridgeY + eave) * slope;
    const [x0, x1] = [-eave, PLAN.w + eave];
    ctx.save();
    ctx.globalAlpha *= Math.min(1, closed * 1.8);
    const gable = this.camera.nearX > 0 ? PLAN.w : 0;
    this.face([[gable, 0, z], [gable, PLAN.h, z], [gable, ridgeY, z + ridgeY * slope]], kk.modelWallSide);
    const side = (edgeY: number, shade: number) => {
      this.face([[x0, edgeY, z], [x1, edgeY, z], [x1, ridgeY, ridgeZ], [x0, ridgeY, ridgeZ]], kk.roof, shade);
      for (let row = 1; row < 10; row += 1) {
        const y = edgeY + ((ridgeY - edgeY) * row) / 10;
        const height = z + ((ridgeZ - z) * row) / 10;
        this.line([[x0, y, height], [x1, y, height]], kk.roofShade, 1.6);
      }
    };
    const isNearMax = this.camera.nearY > 0;
    side(isNearMax ? -eave : PLAN.h + eave, 0.12);
    side(isNearMax ? PLAN.h + eave : -eave, 0);
    ctx.lineCap = "round";
    this.line([[x0, ridgeY, ridgeZ], [x1, ridgeY, ridgeZ]], kk.roofShade, 4);
    ctx.restore();
  }
}

export const DEFAULT_TURN = -34;

/** Draws the home inside `area`. `rise` gives each room 0 (outline) to 1 (built); `roof` 0 to 1. */
export function drawHome(
  ctx: CanvasRenderingContext2D,
  area: Rect,
  options: { plan: PlanRoom[]; theme: Theme; turn: number; rise: (index: number) => number; roof: number }
) {
  const { plan, roof } = options;
  const scale = Math.min(area.w / 372, area.h / 350);
  const camera = new Camera(
    54 + 8 * roof,
    options.turn + 6 * roof,
    scale,
    { x: PLAN.w / 2, y: PLAN.h / 2 },
    { x: area.x + area.w / 2, y: area.y + area.h * 0.58 }
  );
  const r = new Renderer(ctx, camera, COLORS[options.theme]);
  r.base(PLAN.w, PLAN.h);
  for (const i of paintOrder(plan.map((room) => room.rect), camera)) r.room(plan[i], Math.max(0, options.rise(i)));
  r.roof(roof);
}

/** The furniture of one room without walls, centred on `at`. `size` is the width it takes on screen. */
export function drawFurniture(
  ctx: CanvasRenderingContext2D,
  kind: RoomKind,
  at: { x: number; y: number },
  size: number,
  drop: number,
  turn = DEFAULT_TURN
) {
  const rect: Rect = { x: 0, y: 0, w: 104, h: 84 };
  const camera = new Camera(54, turn, size / 140, { x: 52, y: 42 }, at);
  const r = new Renderer(ctx, camera, COLORS.light);
  const boxes = boxesOf({ kind, rect }).map((box) => ({ ...box, height: box.height * 1.7 }));
  for (const box of boxes) r.face(r.floor(box, 0), MODEL.ink, 0, 0.22 * clamp(1 - drop / 160));
  for (const i of paintOrder(boxes, camera)) r.block(boxes[i], drop, drop + boxes[i].height, boxes[i].color);
}

const CORNER = { w: 220, h: 190, wall: 150 };
const CRACKS: Array<Array<[number, number]>> = [
  [[142, 0], [150, 20], [138, 36], [152, 56], [145, 74], [158, 92], [149, 108]],
  [[196, 150], [188, 128], [199, 112], [190, 92], [201, 76]],
  [[24, 0], [32, 16], [22, 30], [33, 44]],
];
const SCRATCHES: Array<Array<[number, number]>> = [
  [[120, 150], [154, 160], [178, 154]],
  [[170, 100], [190, 122], [196, 142]],
  [[52, 160], [76, 172], [98, 168]],
];

/** A corner of one room that travels from move-in (0) to move-out (1). */
export function drawCorner(
  ctx: CanvasRenderingContext2D,
  area: Rect,
  options: { kind: RoomKind; theme: Theme; time: number; known: number; added: number; keepsFurniture?: boolean; turn?: number }
) {
  const { kind, time, keepsFurniture = false } = options;
  const kk = COLORS[options.theme];
  const { w, h, wall } = CORNER;
  const camera = new Camera(
    58,
    options.turn ?? 42,
    Math.min(area.w / 380, area.h / 352),
    { x: w / 2, y: h / 2 },
    { x: area.x + area.w / 2, y: area.y + area.h * 0.68 }
  );
  const r = new Renderer(ctx, camera, kk);
  const floor: Rect = { x: 0, y: 0, w, h };
  r.block({ x: -12, y: -12, w: w + 24, h: h + 24 }, -18, -10, kk.modelBase);
  r.block(floor, -9, 0, MODEL[kind]);
  ctx.save();
  ctx.globalAlpha *= 0.12;
  for (let x = 22; x < w; x += 22) r.line([[x, 0, 0], [x, h, 0]], MODEL.ink, 1);
  ctx.restore();

  const back = (x: number, v: number, width: number, height: number): Point3[] => [
    [x, 0, wall - v], [x + width, 0, wall - v], [x + width, 0, wall - v - height], [x, 0, wall - v - height],
  ];
  const left = (u: number, v: number, width: number, height: number): Point3[] => {
    const y = h - u;
    return [[0, y, wall - v], [0, y - width, wall - v], [0, y - width, wall - v - height], [0, y, wall - v - height]];
  };
  r.face(back(0, 0, w, wall), kk.modelWall);
  r.face(back(0, 143, w, 7), kk.modelWallSide);
  r.face(left(0, 0, h, wall), kk.modelWallSide);
  r.face(left(0, 143, h, 7), kk.modelWallSide, 0.16);
  r.face(left(52, 24, 88, 74), MODEL.white);
  r.face(left(58, 30, 35, 62), MODEL.banyo);
  r.face(left(99, 30, 35, 62), MODEL.banyo);
  const picture = keepsFurniture ? 1 : clamp(1 - time / 0.45);
  if (picture > 0) {
    r.face(back(40, 34, 62, 46), MODEL.wood, 0, picture);
    r.face(back(46, 40, 50, 34), MODEL.mutfak, 0, picture);
  }

  const weight = Math.max(1, camera.scale);
  for (const path of SCRATCHES.slice(0, options.known)) {
    r.partial(path.map(([x, y]) => camera.project([x, y, 0.2])), MODEL.scratch, 4 * weight, 1);
  }
  const drawn = clamp((time - 0.35) / 0.65);
  for (const path of drawn > 0 ? CRACKS.slice(0, options.added) : []) {
    r.partial(path.map(([x, v]) => camera.project([x, 0, wall - v])), MODEL.crack, 5 * weight, drawn);
  }
  const presence = keepsFurniture ? 1 : clamp(1 - time / 0.6);
  if (presence > 0.02) {
    r.furniture(boxesOf({ kind, rect: floor }).map((box) => ({ ...box, height: box.height * 1.9 })), 0, presence);
  }
}
