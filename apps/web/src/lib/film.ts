import { DEFAULT_TURN, SAMPLE_ROOMS, clamp, drawFurniture, drawHome, layout, settle, type Rect, type RoomKind, type Theme } from "./maket";
import { COLORS, MODEL, MOTION } from "./tokens";

/**
 * The opening film: one function of time, drawn on one canvas.
 * Full-screen colours never change faster than every 380 ms (under three flashes a second).
 */
export interface FilmCopy {
  sign: { wide: string[]; tall: string[] };
  rooms: Array<{ word: string; kind: RoomKind }>;
  before: string[];
  after: string[];
  question: string[];
  approved: string;
  /** Today, as three parts, so the stamp can stack on tall screens. */
  date: [string, string, string];
}

const INK = MODEL.ink;
const ROOF = COLORS.light.roof;

/** Seconds at which each scene starts. */
const AT = { rooms: 2.4, before: 5.7, flash: 7.3, after: 7.72, crack: 9.3, open: 9.75, stamp: 11.5, band: 12.35, home: 13.5, glide: 16.1, end: 17 };
export const FILM_SECONDS = AT.end;
export const COPY_APPEARS = AT.glide + 0.35;

const SIGN_CUTS: Array<[number, string, string]> = [
  [0, ROOF, MODEL.white],
  [0.7, MODEL.mutfak, INK],
  [1.13, INK, MODEL.banyo],
  [1.56, MODEL.yatak, INK],
  [1.98, MODEL.balkon, MODEL.cream],
];

const span = (t: number, from: number, to: number) => clamp((t - from) / (to - from));
const glide = (p: number) => (p < 0.5 ? 4 * p ** 3 : 1 - (-2 * p + 2) ** 3 / 2);
const out = (p: number) => 1 - (1 - p) ** 4;

const plan = layout(SAMPLE_ROOMS);

/** Breaks a sentence into short lines, so it can be large on a narrow screen. */
function narrow(lines: string[]): string[] {
  const result: string[] = [];
  for (const word of lines.join(" ").split(" ")) {
    const last = result.at(-1);
    if (last && last.length + word.length < 10) result[result.length - 1] = `${last} ${word}`;
    else result.push(word);
  }
  return result;
}

export function drawFilm(
  ctx: CanvasRenderingContext2D,
  w: number,
  h: number,
  t: number,
  options: { copy: FilmCopy; theme: Theme; family: string; home: Rect; turn: number; roof: number }
) {
  const { copy, theme, family } = options;
  const kk = COLORS[theme];
  const isTall = h > w * 1.05;

  const fill = (color: string) => {
    ctx.fillStyle = color;
    ctx.fillRect(0, 0, w, h);
  };
  /** Sets lines as large as the box allows and returns the baseline geometry. */
  const type = (lines: string[], box: Rect, color: string, align: "center" | "left" = "center", max = Infinity) => {
    ctx.font = `800 100px ${family}`;
    ctx.letterSpacing = "-4px";
    const widest = Math.max(...lines.map((line) => ctx.measureText(line).width));
    const size = Math.min(max, (box.w / widest) * 100, box.h / (lines.length * 0.92) );
    ctx.font = `800 ${size}px ${family}`;
    ctx.letterSpacing = `${-size * 0.04}px`;
    ctx.textAlign = align;
    ctx.textBaseline = "alphabetic";
    ctx.fillStyle = color;
    const lineHeight = size * 0.92;
    const x = align === "center" ? box.x + box.w / 2 - size * 0.02 : box.x;
    const first = box.y + (box.h - lineHeight * lines.length) / 2 + lineHeight * 0.5 + size * 0.36;
    lines.forEach((line, i) => ctx.fillText(line, x, first + i * lineHeight));
    return size;
  };
  const inset = (dx: number, dy: number): Rect => ({ x: w * dx, y: h * dy, w: w * (1 - 2 * dx), h: h * (1 - 2 * dy) });

  if (t >= AT.home) {
    // The house takes the whole screen, closes its roof, then moves to its place beside the text.
    const p = span(t, AT.home, AT.home + 0.55);
    const move = glide(span(t, AT.glide, AT.end));
    if (p === 1 && t < AT.end) fill(kk.bg);
    if (p < 1) {
      fill(ROOF);
      ctx.fillStyle = kk.bg;
      ctx.beginPath();
      const top = h * (1 - out(p));
      ctx.moveTo(0, top + h * 0.12 * (1 - p));
      ctx.lineTo(w, top - h * 0.12 * (1 - p));
      ctx.lineTo(w, h);
      ctx.lineTo(0, h);
      ctx.fill();
    }
    const stage: Rect = isTall ? { x: w * 0.02, y: h * 0.14, w: w * 0.96, h: h * 0.5 } : { x: w * 0.2, y: h * 0.06, w: w * 0.6, h: h * 0.68 };
    const mix = (a: number, b: number) => a + (b - a) * move;
    const home = options.home;
    const since = (t - AT.home - 0.25) * 1000;
    const closed = settle(span(t, AT.home + 1.35, AT.home + 1.35 + MOTION.roofMs / 1000), 0.7);
    drawHome(ctx, { x: mix(stage.x, home.x), y: mix(stage.y, home.y), w: mix(stage.w, home.w), h: mix(stage.h, home.h) }, {
      plan,
      theme,
      turn: options.turn + (1 - out(span(t, AT.home, AT.end))) * -28,
      rise: (i) => settle((since - i * 70) / MOTION.modelRiseMs),
      roof: closed * (1 - glide(span(t, AT.glide, AT.end))) + options.roof,
    });
    const name = span(t, AT.home + 1.75, AT.home + 2.1) * (1 - span(t, AT.glide, AT.glide + 0.3));
    if (name > 0) {
      ctx.save();
      ctx.globalAlpha = name;
      type(["KiraKanıt"], { x: w * 0.1, y: h * (isTall ? 0.62 : 0.74), w: w * 0.8, h: h * 0.16 }, kk.ink);
      ctx.restore();
    }
    return;
  }

  if (t < AT.rooms) {
    // A window sign: the word never moves, only its colours are cut.
    const [, ground, letters] = SIGN_CUTS.findLast(([at]) => t >= at) ?? SIGN_CUTS[0];
    fill(ground);
    const frame = Math.min(w, h) * 0.035;
    ctx.strokeStyle = letters;
    ctx.lineWidth = frame * 0.45;
    ctx.strokeRect(frame, frame, w - 2 * frame, h - 2 * frame);
    type(isTall ? copy.sign.tall : copy.sign.wide, inset(0.09, 0.1), letters);
    return;
  }

  if (t < AT.before) {
    // One room per cut. Its furniture drops on the letters and settles.
    const each = (AT.before - AT.rooms) / copy.rooms.length;
    const index = Math.min(copy.rooms.length - 1, Math.floor((t - AT.rooms) / each));
    const { word, kind } = copy.rooms[index];
    const since = t - AT.rooms - index * each;
    fill(MODEL[kind]);
    const box = inset(0.05, 0.16);
    const size = type([word], box, INK, "center", h * 0.62);
    const spread = Math.min(isTall ? w * 0.86 : h * 0.72, size * 2);
    const side = index % 2 === 0 ? 1 : -1;
    drawFurniture(
      ctx,
      kind,
      { x: w / 2 + side * w * (isTall ? 0.12 : 0.24), y: h / 2 + size * (isTall ? 0.75 : 0.52) },
      spread,
      230 * (1 - settle(clamp(since / 0.34), 0.6)),
      DEFAULT_TURN + side * 6
    );
    return;
  }

  const statement = (lines: string[]) => {
    fill(COLORS.light.bg);
    if (isTall) type(narrow(lines), inset(0.08, 0.2), INK, "left");
    else type(lines, inset(0.1, 0.2), INK, "left", h * 0.23);
  };
  if (t < AT.flash) return statement(copy.before);
  if (t < AT.after) {
    // The damage itself, once, close up.
    fill(MODEL.white);
    ctx.fillStyle = COLORS.light.modelWallSide;
    ctx.fillRect(0, h * 0.86, w, h * 0.14);
    crackLine(ctx, w, h, MODEL.crack, Math.min(w, h) * 0.035, out(span(t, AT.flash, AT.flash + 0.3)));
    return;
  }

  // The last sentence cracks down the middle and opens onto the question.
  const opened = out(span(t, AT.open, AT.open + 0.7));
  if (opened < 1) statement(copy.after);
  if (t >= AT.crack && opened === 0) crackLine(ctx, w, h, ROOF, Math.min(w, h) * 0.018, span(t, AT.crack, AT.open));
  if (opened > 0 && t < AT.stamp) {
    const gap = (opened * w * 1.15) / 2;
    ctx.save();
    if (opened < 1) {
      const points = crackPoints(w, h);
      ctx.beginPath();
      points.forEach(([x, y], i) => ctx[i === 0 ? "moveTo" : "lineTo"](x - gap, y));
      [...points].reverse().forEach(([x, y]) => ctx.lineTo(x + gap, y));
      ctx.clip();
    }
    fill(ROOF);
    type(isTall ? narrow(copy.question) : copy.question, inset(0.08, 0.2), MODEL.white, "center", h * 0.26);
    ctx.restore();
    return;
  }
  if (t < AT.stamp) return;

  // Today's date is stamped over everything; a roof-coloured band carries the answer across it.
  fill(MODEL.mutfak);
  const hit = 1 + 0.55 * (1 - out(span(t, AT.stamp, AT.stamp + 0.22)));
  ctx.save();
  ctx.translate(w / 2, h / 2);
  ctx.rotate(-0.05);
  ctx.scale(hit, hit);
  ctx.translate(-w / 2, -h / 2);
  const stamp = isTall ? inset(0.09, 0.17) : inset(0.06, 0.24);
  ctx.strokeStyle = INK;
  ctx.lineWidth = Math.min(w, h) * 0.018;
  ctx.beginPath();
  ctx.roundRect(stamp.x, stamp.y, stamp.w, stamp.h, Math.min(w, h) * 0.05);
  ctx.stroke();
  const pad = Math.min(stamp.w, stamp.h) * 0.08;
  type(isTall ? copy.date : [copy.date.join(".")], { x: stamp.x + pad, y: stamp.y + pad, w: stamp.w - 2 * pad, h: stamp.h - 2 * pad }, INK);
  ctx.restore();

  const across = out(span(t, AT.band, AT.band + 0.45));
  if (across > 0) {
    const grow = glide(span(t, AT.home - 0.35, AT.home));
    const height = h * (isTall ? 0.2 : 0.26);
    ctx.save();
    ctx.translate(w / 2, h / 2);
    ctx.rotate(0.05 * (1 - grow));
    ctx.fillStyle = ROOF;
    const reach = Math.hypot(w, h);
    const tall = height + (reach - height) * grow;
    ctx.fillRect(-reach / 2 - (1 - across) * reach, -tall / 2, reach, tall);
    ctx.globalAlpha = 1 - span(grow, 0, 0.5);
    ctx.translate(-w / 2 - (1 - across) * reach, -h / 2);
    type([copy.approved], { x: w * 0.06, y: h / 2 - height / 2, w: w * 0.88, h: height }, MODEL.white, "center", height * 0.62);
    ctx.restore();
  }
}

function crackPoints(w: number, h: number): Array<[number, number]> {
  const steps = [0.02, -0.03, 0.035, -0.02, 0.045, -0.035, 0.02, -0.03, 0.01];
  return steps.map((dx, i) => [w * (0.5 + dx * (h > w ? 2 : 1)), (h * (i * 1.04 - 0.16)) / (steps.length - 1.3)]);
}

function crackLine(ctx: CanvasRenderingContext2D, w: number, h: number, color: string, width: number, amount: number) {
  const points = crackPoints(w, h);
  const reach = amount * (points.length - 1);
  ctx.beginPath();
  ctx.moveTo(...points[0]);
  for (let i = 1; i < points.length && i - 1 < reach; i += 1) {
    const p = Math.min(1, reach - i + 1);
    ctx.lineTo(points[i - 1][0] + (points[i][0] - points[i - 1][0]) * p, points[i - 1][1] + (points[i][1] - points[i - 1][1]) * p);
  }
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.lineJoin = "miter";
  ctx.stroke();
  ctx.lineJoin = "round";
}
