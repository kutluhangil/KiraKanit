"use client";

import { useEffect, useRef, useState } from "react";
import { clamp, drawCorner } from "@/lib/maket";
import { useCanvas, useTheme } from "./useCanvas";

interface EssayProps {
  copy: { title: string; paragraphs: string[]; slider: string; start: string; end: string; modelLabel: string };
}

/** The story of one room. Reading moves the room from move-in to move-out; the slider does the same by hand. */
export function Essay({ copy }: EssayProps) {
  const theme = useTheme();
  const text = useRef<HTMLDivElement>(null);
  const [time, setTime] = useState(0);
  const { ref } = useCanvas((ctx, w, h) =>
    drawCorner(ctx, { x: 0, y: 0, w, h }, { kind: "salon", theme, time, known: 1, added: 1 })
  );

  useEffect(() => {
    let frame = 0;
    const read = () => {
      frame = 0;
      const box = text.current;
      if (!box) return;
      const { top, height } = box.getBoundingClientRect();
      const line = innerHeight * 0.62;
      const words = box.querySelectorAll<HTMLElement>("[data-word]");
      const progress = clamp((line - top) / height);
      const written = Math.ceil(progress * words.length);
      words.forEach((word, i) => word.classList.toggle("is-ahead", i >= written));
      setTime(clamp((progress - 0.2) / 0.75));
    };
    const schedule = () => (frame ||= requestAnimationFrame(read));
    read();
    addEventListener("scroll", schedule, { passive: true });
    addEventListener("resize", schedule);
    return () => {
      cancelAnimationFrame(frame);
      removeEventListener("scroll", schedule);
      removeEventListener("resize", schedule);
    };
  }, []);

  return (
    <section className="essay" aria-labelledby="essay-title">
      <div className="essay-room">
        <canvas ref={ref} role="img" aria-label={copy.modelLabel} />
        <label className="range">
          <span className="sr-only">{copy.slider}</span>
          <input type="range" min={0} max={100} value={Math.round(time * 100)} onChange={(e) => setTime(Number(e.target.value) / 100)} />
          <span className="range-ends" aria-hidden>
            <span>{copy.start}</span>
            <span>{copy.end}</span>
          </span>
        </label>
      </div>
      <div className="essay-text">
        <h2 id="essay-title">{copy.title}</h2>
        <div ref={text}>
          {copy.paragraphs.map((paragraph) => (
            <p key={paragraph.slice(0, 24)}>
              {paragraph.split(" ").map((word, i) => (
                <span key={i} data-word>
                  {word}{" "}
                </span>
              ))}
            </p>
          ))}
        </div>
      </div>
    </section>
  );
}
