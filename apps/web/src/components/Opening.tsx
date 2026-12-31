"use client";

import Link from "next/link";
import { useCallback, useEffect, useRef, useState } from "react";
import { COPY_APPEARS, FILM_SECONDS, drawFilm, type FilmCopy } from "@/lib/film";
import { FILM_CLASS, FILM_SEEN } from "@/lib/filmGate";
import { DEFAULT_TURN, clamp, settle, type RoomKind } from "@/lib/maket";
import { MOTION } from "@/lib/tokens";
import { TURN_RANGE } from "./HomeModel";
import { prefersReducedMotion, useCanvas, useTheme } from "./useCanvas";

export interface OpeningCopy {
  title: string;
  body: string;
  cta: string;
  demoHref: string;
  stores: string;
  skip: string;
  replay: string;
  roofOpen: string;
  roofClose: string;
  modelLabel: string;
  film: Omit<FilmCopy, "date" | "rooms"> & { rooms: Array<{ word: string; kind: string }> };
}

function today(): [string, string, string] {
  const parts = new Intl.DateTimeFormat("tr-TR", { day: "2-digit", month: "2-digit", year: "numeric" }).formatToParts(new Date());
  const part = (type: string) => parts.find((p) => p.type === type)?.value ?? "";
  return [part("day"), part("month"), part("year")];
}

export function Opening({ copy }: { copy: OpeningCopy }) {
  const theme = useTheme();
  const slot = useRef<HTMLDivElement>(null);
  const time = useRef(FILM_SECONDS);
  const turn = useRef(DEFAULT_TURN);
  const roof = useRef(0);
  const drag = useRef<{ x: number; turn: number } | null>(null);
  const [isPlaying, setPlaying] = useState(false);
  const [isRoofClosed, setRoofClosed] = useState(false);
  const [film] = useState<FilmCopy>(() => ({
    ...copy.film,
    rooms: copy.film.rooms.map((room) => ({ word: room.word, kind: room.kind as RoomKind })),
    date: today(),
  }));

  const { ref, redraw } = useCanvas((ctx, w, h) => {
    const box = slot.current;
    if (!box) return;
    const canvasTop = ctx.canvas.getBoundingClientRect();
    const target = box.getBoundingClientRect();
    drawFilm(ctx, w, h, time.current, {
      copy: film,
      theme,
      family: getComputedStyle(ctx.canvas).fontFamily,
      home: { x: target.left - canvasTop.left, y: target.top - canvasTop.top, w: target.width, h: target.height },
      turn: turn.current,
      roof: roof.current,
    });
  });

  const finish = useCallback(() => {
    time.current = FILM_SECONDS;
    document.documentElement.classList.remove(FILM_CLASS);
    try {
      sessionStorage.setItem(FILM_SEEN, "1");
    } catch {
      // Private windows may refuse storage; the film simply plays again next time.
    }
    setPlaying(false);
  }, []);

  useEffect(() => {
    if (document.documentElement.classList.contains(FILM_CLASS)) setPlaying(true);
  }, []);

  useEffect(() => {
    if (!isPlaying) return;
    let frame = 0;
    let last = 0;
    let isLive = true;
    time.current = 0;
    const tick = (now: number) => {
      // A hidden tab or a slow frame pauses the film instead of skipping scenes.
      time.current += last === 0 ? 0 : Math.min(0.1, (now - last) / 1000);
      last = now;
      if (time.current >= FILM_SECONDS) return finish();
      if (time.current >= COPY_APPEARS) document.documentElement.classList.remove(FILM_CLASS);
      redraw();
      frame = requestAnimationFrame(tick);
    };
    const family = ref.current ? getComputedStyle(ref.current).fontFamily : "sans-serif";
    document.fonts.load(`800 100px ${family}`, "KİRALIK").finally(() => {
      if (isLive) frame = requestAnimationFrame(tick);
    });
    const observer = new IntersectionObserver(([entry]) => !entry.isIntersecting && finish());
    if (ref.current) observer.observe(ref.current);
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && finish();
    addEventListener("keydown", onKey);
    return () => {
      isLive = false;
      cancelAnimationFrame(frame);
      observer.disconnect();
      removeEventListener("keydown", onKey);
    };
  }, [isPlaying, finish, redraw, ref]);

  function toggleRoof() {
    const next = !isRoofClosed;
    setRoofClosed(next);
    const from = roof.current;
    const to = next ? 1 : 0;
    if (prefersReducedMotion()) {
      roof.current = to;
      return;
    }
    const start = performance.now();
    requestAnimationFrame(function tick(now) {
      const p = (now - start) / MOTION.roofMs;
      roof.current = p >= 1 ? to : from + (to - from) * settle(Math.max(0, p), 0.7);
      redraw();
      if (p < 1) requestAnimationFrame(tick);
    });
  }

  function replay() {
    roof.current = 0;
    turn.current = DEFAULT_TURN;
    setRoofClosed(false);
    document.documentElement.classList.add(FILM_CLASS);
    setPlaying(true);
  }

  return (
    <section className="opening" aria-labelledby="opening-title">
      <canvas ref={ref} className="opening-canvas" aria-hidden />
      <div className="opening-inner">
        <div className="opening-copy">
          <h1 id="opening-title">{copy.title}</h1>
          <p className="lead">{copy.body}</p>
          <Link className="btn btn-action" href={copy.demoHref} prefetch={false}>
            {copy.cta}
          </Link>
          <p className="note">{copy.stores}</p>
        </div>
        <div className="opening-model">
          <div
            ref={slot}
            className="opening-slot"
            role="img"
            aria-label={copy.modelLabel}
            onPointerDown={(e) => {
              drag.current = { x: e.clientX, turn: turn.current };
              e.currentTarget.setPointerCapture(e.pointerId);
            }}
            onPointerMove={(e) => {
              if (!drag.current) return;
              turn.current = clamp(drag.current.turn - (e.clientX - drag.current.x) * 0.4, ...TURN_RANGE);
              redraw();
            }}
            onPointerUp={() => (drag.current = null)}
            onPointerCancel={() => (drag.current = null)}
          />
          <div className="opening-controls">
            <button type="button" className="btn btn-quiet" onClick={toggleRoof}>
              {isRoofClosed ? copy.roofOpen : copy.roofClose}
            </button>
            <button type="button" className="btn btn-quiet needs-motion" onClick={replay}>
              {copy.replay}
            </button>
          </div>
        </div>
      </div>
      {isPlaying && (
        <button type="button" className="btn btn-skip" onClick={finish}>
          {copy.skip}
        </button>
      )}
    </section>
  );
}
